# 🧪 Spike: do the hooks exist?

223 throwaway lines that answer one question: can Active Record be batched far beyond association reads **without changing answers**? Results are in [coverage-probe.md](coverage-probe.md). Yes, for every shape listed there except a per-row argument and per-row writes.

**This is not the gem.** Do not grow it into the gem. It exists so the next reader can check the claims.

## What it proved

| Idea | Hook that works |
|---|---|
| Tag records with their siblings | `Relation#exec_queries` |
| Batch `.where`, `.order.first`, `.find_by` on an association | `AssociationRelation` knows its association, and the association knows its owner |
| Batch `.count`, `.sum`, `.exists?`, `.pluck` | `CollectionProxy` forwards to `scope`, then `calculate` / `exists?` / `pluck` with `GROUP BY` |
| Top N per owner | `ROW_NUMBER() OVER (PARTITION BY fk ORDER BY …)` |
| Batch a scope that takes the owner | `UNION ALL`, each arm carrying its owner's index |
| Batch raw key lookups | two looked-up values found in one column of a live cohort name the whole batch |
| Eager loads as hints | drop `includes` / `preload` / `eager_load` values when nothing references the joined table |
| Never hand out a stale row | an epoch per table, bumped by each write |
| Rent, then buy; remember per call site | one hash |

## What it does not prove

- Speed. Nothing was timed.
- PostgreSQL and MySQL. It ran on SQLite.
- Threads, transactions, composite keys, STI edge cases, `strict_loading`, locks, sharding.
- Memory: its cohorts hold strong references.
- Hints: it drops an eager load without the flush points that [06](../idea/06-eager-loading-as-hints.md) requires.
- Patching by `prepend` on private methods is fragile across Rails versions. The gem needs a guard per hook → [autopilot](../idea/10-autopilot.md).

## One lesson

The first version of the key lookup matched any column holding both values. It picked the wrong column and loaded 100 extra rows. The answers stayed right, because rows are handed out by exact key. The fix was to compare **what a key points at**: `authors.id` and `books.author_id` share a domain, `books.id` does not. Rule: *a wrong guess may cost rows, never correctness.*

## Code

```ruby
# frozen_string_literal: true
# Throwaway feasibility spike: "do the hooks exist, and are the answers right?". Not the gem.
module Spike
  Cohort = Struct.new(:records, :memo) { def keys(col) = records.filter_map { |r| r._read_attribute(col) }.uniq }
  EPOCH = Hash.new(0)     # table => writes seen; a batch from an older epoch is never handed out
  PROFILE = {}            # call site + template => true once a second owner was read there
  RECENT = []             # last cohorts, for raw key lookups
  ROLLING = {}            # call site => records found one by one

  module Rec
    attr_accessor :spike_cohort, :spike_unclaimed
  end

  module_function

  def line = Thread.each_caller_location { |l| return l.lineno if l.path.end_with?("coverage.rb") }

  def tag(records)
    return records if records.size < 2 || records.first.spike_cohort
    records.group_by { |r| r.class.base_class }.each_value { |rs| c = Cohort.new(rs, {}); rs.each { |r| r.spike_cohort = c }; RECENT.unshift(c) }
    RECENT.pop while RECENT.size > 8
    records
  end

  def tag_joined(records, tree)
    tree.each do |node|
      (node.is_a?(Hash) ? node : { node => [] }).each do |name, nested|
        kids = records.flat_map { |r| r.association(name).target }.compact.uniq
        tag_joined(tag(kids), Array.wrap(nested))
      end
    end
  end

  # rent once, then buy; a warm call site buys at once
  def buy?(memo, key)
    site = [line, key]
    return true if PROFILE[site]
    return (memo[key] = :rented) && false unless memo.key?(key)
    PROFILE[site] = true
  end

  def site(rel)
    return unless rel.is_a?(ActiveRecord::AssociationRelation)
    ref = rel.proxy_association.reflection
    return if ref.through_reflection? || ref.belongs_to? || ref.scope&.arity.to_i != 0
    return if rel.lock_value || rel.offset_value || rel.group_values.any? || rel.eager_loading?
    c = rel.proxy_association.owner.spike_cohort
    [rel.proxy_association.owner, ref, c] if c
  end

  def batched(rel, kind)
    owner, ref, cohort = site(rel)
    return yield unless cohort
    fk = ref.foreign_key
    pk = ref.active_record_primary_key
    template = rel.klass.unscoped.merge(rel.unscope(where: fk))
    key = [ref.name, kind, template.to_sql]
    slot = cohort.memo[key]
    unless slot.is_a?(Hash) && slot[:epoch] == EPOCH[rel.klass.table_name]
      return yield unless buy?(cohort.memo, key)
      epoch = EPOCH[rel.klass.table_name]
      cohort.memo[key] = slot = { epoch:, data: load(template.where(fk => cohort.keys(pk)), fk, kind, rel) }
    end
    slot[:data].call(owner._read_attribute(pk))
  end

  def load(all, fk, kind, rel)
    case kind
    in :records
      if (n = rel.limit_value)
        t = rel.klass.quoted_table_name
        order = all.arel.orders.map { |o| o.respond_to?(:to_sql) ? o.to_sql : o }.join(", ")
        ranked = all.except(:limit, :order).select("#{t}.*, ROW_NUMBER() OVER (PARTITION BY #{t}.#{fk} ORDER BY #{order.presence || "#{t}.id"}) AS spike_rn")
        all = rel.klass.unscoped.from(ranked, t).where("spike_rn <= ?", n).order("spike_rn")
      end
      rows = tag(all.to_a).group_by { |r| r._read_attribute(fk) }
      ->(id) { rows.delete(id) || [] }
    in [:calc, op, col]
      h = all.group(fk).calculate(op, col)
      ->(id) { h.fetch(id) { %i[count sum].include?(op) ? 0 : nil } }
    in :exists
      ids = all.distinct.pluck(fk).to_set
      ->(id) { ids.include?(id) }
    in [:pluck, cols]
      h = all.pluck(fk, *cols).group_by(&:first).transform_values { |v| v.map { |r| cols.one? ? r[1] : r.drop(1) } }
      ->(id) { h.fetch(id, []) }
    end
  end

  # raw key lookup: two values from one column of a live cohort name the whole batch
  LOOKUPS = {}
  def lookup(klass, col, value, single)
    key = [line, klass.name, col]
    slot = LOOKUPS[key]
    epoch = EPOCH[klass.table_name]
    if slot && slot[:rows] && slot[:epoch] == epoch && slot[:rows].key?(value)
      return slot[:rows].delete(value).then { |r| single ? r.first : r }
    end
    seen = slot && slot[:epoch] == epoch ? slot[:seen] : nil
    LOOKUPS[key] = { epoch:, seen: value }
    if seen && seen != value && (vals = provenance(klass, col, seen, value))
      rows = tag(klass.unscoped.where(col => vals).to_a).group_by { |r| r._read_attribute(col) }
      vals.each { |v| rows[v] ||= [] }
      LOOKUPS[key] = { epoch:, seen: value, rows: }
      return rows.delete(value).then { |r| single ? r.first : r }
    end
    yield
  end

  # which table a key column points at: authors.id and books.author_id share the domain Author
  def domain(klass, col)
    return klass.base_class.name if col == klass.primary_key
    klass.reflect_on_all_associations(:belongs_to).find { |r| !r.polymorphic? && r.foreign_key == col }&.klass&.base_class&.name
  end

  def provenance(klass, col, a, b)
    want = domain(klass, col) or return
    RECENT.each do |c|
      k = c.records.first.class
      k.column_names.each do |n|
        next unless domain(k, n) == want
        keys = c.keys(n)
        return keys if keys.include?(a) && keys.include?(b)
      end
    end
    nil
  end

  module Rel
    def exec_queries(&)
      # hand-written eager loading is a hint: nothing loads until it is read
      hinted = includes_values | preload_values | eager_load_values
      joined = references_values.any? || where_clause.any? && eager_load_values.any? || order_values.any? && eager_load_values.any?
      @values = @values.except(:includes, :preload, :eager_load) if hinted.any? && !joined
      rows = Spike.batched(self, :records) do
        eq = where_clause.send(:predicates)
        simple = eq.one? && eq.first.is_a?(Arel::Nodes::Equality) && instance_of?(klass.const_get(:ActiveRecord_Relation)) && @values.keys == [:where] && !@spike_raw
        col = eq.first.left.name if simple
        if simple && col.end_with?("_id")
          Spike.lookup(klass, col, eq.first.right.value_before_type_cast, false) { super }
        else
          super
        end
      end
      Spike.tag(rows)
      Spike.tag_joined(rows, hinted) if joined && hinted.any?
      rows
    end
    def calculate(op, col = nil) = Spike.site(self) && !block_given? ? Spike.batched(self, [:calc, op.to_sym, col || :all]) { super } : super
    def exists?(cond = :none) = cond == :none && Spike.site(self) ? Spike.batched(self, :exists) { super } : super
    def pluck(*cols) = Spike.site(self) ? Spike.batched(self, [:pluck, cols]) { super } : super
  end

  module Proxy
    def calculate(...) = scope.calculate(...)
    def pluck(...) = scope.pluck(...)
    def exists?(...) = scope.exists?(...)
  end

  module Assoc
    def load_target
      if loaded? && (seen = owner.spike_unclaimed&.delete(reflection.name)) && seen != Spike::EPOCH[klass.table_name]
        reset
      end
      c = owner.spike_cohort
      return super if loaded? || c.nil? || target.present? || klass.nil?
      name = reflection.name
      peers = c.records.select { |r| r.class.reflect_on_association(name) && !r.association(name).loaded? }
      return super unless Spike.buy?(c.memo, name)
      ref = reflection
      if ref.scope && ref.scope.arity != 0
        union(peers, name)
      elsif ref.scope && !ref.through_reflection? && klass.unscoped.instance_exec(&ref.scope).then { |s| s.limit_value || (ref.has_one? && s.order_values.any?) }
        s = klass.unscoped.instance_exec(&ref.scope)
        s = s.limit(1) if ref.has_one?
        get = Spike.load(s.where(ref.foreign_key => peers.map { |r| r._read_attribute(ref.active_record_primary_key) }), ref.foreign_key, :records, s)
        peers.each { |r| rows = get.call(r.id); r.association(name).target = ref.has_one? ? rows.first : rows }
      else
        ActiveRecord::Associations::Preloader.new(records: peers, associations: name).call
        Spike.tag(peers.flat_map { |r| r.association(name).target }.compact.uniq)
      end
      peers.each { |r| (r.spike_unclaimed ||= {})[name] = Spike::EPOCH[r.association(name).klass&.table_name] unless r.equal?(owner) }
      target
    end

    # any relation, one round trip: UNION ALL, each arm carrying its owner's index
    def union(peers, name)
      sql = peers.each_with_index.map { |r, i| "SELECT #{i} AS spike_i, u#{i}.* FROM (#{r.association(name).scope.to_sql}) u#{i}" }.join(" UNION ALL ")
      rows = klass.find_by_sql(sql).group_by { |r| r["spike_i"] }
      peers.each_with_index { |r, i| r.association(name).target = rows.fetch(i, []) }
    end
  end

  module Singular
    def reader = (load_target; super)
  end

  module Finders
    def find_by(*args)
      h = args.first
      return super unless args.one? && h.is_a?(Hash) && h.one? && h.keys.first.to_s == primary_key && h.values.first.is_a?(Integer)
      Spike.lookup(self, primary_key, h.values.first, true) { super }
    end

    def find(*args)
      super.tap do |r|
        next unless r.is_a?(ActiveRecord::Base) && r.spike_cohort.nil?
        c = Spike::ROLLING[[Spike.line, name]] ||= Spike::Cohort.new([], {})
        c.records << r
        r.spike_cohort = c
      end
    end
  end
end
ActiveRecord::Base.prepend(Spike::Rec)
ActiveRecord::Base.singleton_class.prepend(Spike::Finders)
ActiveRecord::Relation.prepend(Spike::Rel)
ActiveRecord::Associations::CollectionProxy.prepend(Spike::Proxy)
ActiveRecord::Associations::CollectionAssociation.prepend(Spike::Assoc)
ActiveRecord::Associations::SingularAssociation.prepend(Spike::Assoc, Spike::Singular)
ActiveSupport::Notifications.subscribe("sql.active_record") do |*, p|
  if (m = p[:sql].match(/\A\s*(?:INSERT INTO|UPDATE|DELETE FROM)\s+"?(\w+)/i)) then Spike::EPOCH[m[1]] += 1 end
end
```
