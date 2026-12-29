# 📏 Coverage probe: which query shapes are really batched

Cells are **queries / rows instantiated**. ❌ means the result differs from plain Rails. 20 authors, 10 books each, 2 reviews per book.

Run on 2026-12-29: Ruby 4.1.0, Active Record 8.1.4.1, SQLite in memory, jit_preloader 8.0.0, Goldiloader 6.1.0, ar_lazy_preload 2.1.3, all in automatic mode. *Spike* is the throwaway prototype in [spike.md](spike.md): *cold* is the first run of a call site, *warm* the second. The three gems give the same numbers on both runs.

This counts queries and rows. **It measures no time**, so it supports no "faster" claim.

## Plain association reads: solved, with holes

| Shape | Plain Rails | jit_preloader | Goldiloader | ar_lazy_preload | Spike, cold | Spike, warm |
|---|---:|---:|---:|---:|---:|---:|
| has_many, read all | 21 / 220 | 2 / 220 | 2 / 220 | 2 / 220 | 3 / 220 | 2 / 220 |
| belongs_to | 21 / 40 | 2 / 22 | 2 / 22 | 2 / 22 | 3 / 23 | 2 / 22 |
| polymorphic belongs_to | 21 / 40 | 3 / 40 | 3 / 40 | 3 / 40 | 4 / 40 | 3 / 40 |
| has_many :through | 21 / 40 | 3 / 45 | 3 / 45 | 3 / 45 | 4 / 45 | 3 / 45 |
| 3 levels deep | 221 / 620 | 3 / 620 | 3 / 620 | 3 / 620 | 15 / 620 | 3 / 620 |
| children of an eager_load (JOIN) root | 201 / 600 | 201 / 600 | 2 / 600 | 2 / 600 | 15 / 620 | 3 / 620 |
| records back from a cache (Marshal) | 21 / 220 | 21 / 220 | 2 / 220 | 2 / 220 | 3 / 220 | 2 / 220 |
| association scope with limit | 21 / 80 | 2 / 23 ❌ | 21 / 80 | 2 / 23 ❌ | 3 / 80 | 2 / 80 |

- jit_preloader loses the children of a JOIN root: 201 queries.
- **Wrong rows:** a scope with `limit(3)` should give 60 books. jit_preloader and ar_lazy_preload give 3 in total. Goldiloader is right because it refuses to batch.
- Cache row: under Marshal's older format (this script's default) a gem's context survives. With `load_defaults 7.1` or later it does not; Goldiloader ships a cache helper for that.

## 13 read shapes no gem improves

| Shape | Plain Rails | jit_preloader | Goldiloader | ar_lazy_preload | Spike, cold | Spike, warm |
|---|---:|---:|---:|---:|---:|---:|
| assoc.size | 21 / 20 | 21 / 20 | 21 / 20 | 21 / 20 | 3 / 20 | 2 / 20 |
| assoc.count | 21 / 20 | 21 / 20 | 21 / 20 | 21 / 20 | 3 / 20 | 2 / 20 |
| assoc.sum(:col) | 21 / 20 | 21 / 20 | 21 / 20 | 21 / 20 | 3 / 20 | 2 / 20 |
| assoc.exists? | 21 / 20 | 21 / 20 | 21 / 20 | 21 / 20 | 3 / 20 | 2 / 20 |
| assoc.any? | 21 / 20 | 21 / 20 | 21 / 20 | 21 / 20 | 3 / 20 | 2 / 20 |
| assoc.pluck(:id) | 21 / 20 | 21 / 20 | 21 / 20 | 21 / 20 | 3 / 20 | 2 / 20 |
| assoc.where(...) | 21 / 120 | 21 / 120 | 21 / 120 | 21 / 120 | 3 / 125 | 2 / 120 |
| assoc.order(...).first | 21 / 40 | 21 / 40 | 21 / 40 | 21 / 40 | 3 / 41 | 2 / 40 |
| assoc.find_by(...) | 21 / 40 | 21 / 40 | 21 / 40 | 21 / 40 | 21 / 40 | 21 / 40 |
| association scope taking the owner | 21 / 220 | 21 / 220 | 21 / 220 | 21 / 220 | 3 / 220 | 2 / 220 |
| Model.find_by(id: fk) in a loop | 41 / 60 | 41 / 60 | 41 / 60 | 41 / 60 | 5 / 62 | 4 / 61 |
| Model.where(fk: id) in a loop | 21 / 220 | 21 / 220 | 21 / 220 | 21 / 220 | 3 / 230 | 3 / 230 |
| records found one by one, then traversed | 41 / 220 | 41 / 220 | 41 / 220 | 41 / 220 | 23 / 220 | 22 / 220 |

The spike brings 11 of the 13 to 2–4 queries when warm. "Found one by one" halves, because the 20 `find` calls already ran. `find_by` with a different argument per row stays at 21: nobody can know the next argument before the code computes it.

## Overfetch

| Shape | Plain Rails | jit_preloader | Goldiloader | ar_lazy_preload | Spike, cold | Spike, warm |
|---|---:|---:|---:|---:|---:|---:|
| has_one with order | 21 / 40 | 2 / 220 | 21 / 40 | 2 / 220 | 3 / 40 | 2 / 40 |
| only the first owner is read | 2 / 30 | 2 / 220 | 2 / 220 | 2 / 220 | 2 / 30 | 2 / 30 |
| includes nobody reads | 3 / 620 | 3 / 620 | 3 / 620 | 3 / 620 | 1 / 20 | 1 / 20 |
| eager_load nobody reads | 1 / 400 | 1 / 400 | 1 / 400 | 1 / 400 | 1 / 20 | 1 / 20 |

All three gems make "only the first owner is read" worse than plain Rails: 220 rows instead of 30. None of them touches an eager load nobody reads.

## Writes

| Shape | Plain Rails | jit_preloader | Goldiloader | ar_lazy_preload | Spike, cold | Spike, warm |
|---|---:|---:|---:|---:|---:|---:|
| write to a sibling's row mid-loop | 5 / 22 | 4 / 22 ❌ | 4 / 22 ❌ | 4 / 22 ❌ | 5 / 23 | 5 / 23 |
| update! per row | 21 / 20 | 21 / 20 | 21 / 20 | 21 / 20 | 21 / 20 | 21 / 20 |

**Stale rows:** all three gems return the value from before the write. The spike's write epochs fix it. `update!` per row runs callbacks, so no gem can merge it; it can only be reported.

## Run it

Save the code below as `coverage.rb` and the code in [spike.md](spike.md) as `spike.rb`, side by side, outside this repository.

```bash
gem install activerecord:8.1.4.1 sqlite3 jit_preloader goldiloader ar_lazy_preload
for g in none jit_preloader goldiloader ar_lazy_preload spike; do ruby coverage.rb $g > $g.tsv; done
```

Columns: round, shape, queries, rows, digest of the result. A digest that differs from the `none` run is a wrong answer.

```ruby
# frozen_string_literal: true
# Usage: ruby coverage.rb none|jit_preloader|goldiloader|ar_lazy_preload
require "active_record"
require "sqlite3"
require "digest"

GEM = ARGV.fetch(0)
case GEM
when "none" then nil
when "jit_preloader"
  require "jit_preloader"
  JitPreloader.globally_enabled = true
when "goldiloader" then require "goldiloader"
when "ar_lazy_preload"
  require "ar_lazy_preload"
  ArLazyPreload.install_hooks # the railtie does this in an app
  ArLazyPreload.config.auto_preload = true
when "spike" then require_relative "spike"
else abort "unknown gem #{GEM}"
end

ActiveRecord::Base.establish_connection(adapter: "sqlite3", database: ":memory:")
ActiveRecord::Schema.verbose = false
ActiveRecord::Schema.define do
  create_table(:authors) { |t| t.string :name; t.integer :visits, default: 0 }
  create_table(:books) { |t| t.integer :author_id; t.string :title; t.boolean :published; t.integer :pages; t.text :body }
  create_table(:reviews) { |t| t.integer :book_id; t.integer :stars }
  create_table(:taggings) { |t| t.integer :book_id; t.integer :tag_id }
  create_table(:tags) { |t| t.string :name }
  create_table(:notes) { |t| t.references :notable, polymorphic: true; t.string :text }
end

class Author < ActiveRecord::Base
  has_many :books
  has_one :latest_book, -> { order(id: :desc) }, class_name: "Book"
  has_many :top_books, -> { order(pages: :desc).limit(3) }, class_name: "Book"
  has_many :own_books, ->(author) { where("title LIKE ?", "#{author.name}%") }, class_name: "Book"
end
class Book < ActiveRecord::Base
  belongs_to :author
  has_many :reviews
  has_many :taggings
  has_many :tags, through: :taggings
end
class Review < ActiveRecord::Base; belongs_to :book; end
class Tagging < ActiveRecord::Base; belongs_to :book; belongs_to :tag; end
class Tag < ActiveRecord::Base; end
class Note < ActiveRecord::Base; belongs_to :notable, polymorphic: true; end

N = 20
KIDS = 10
tags = Array.new(5) { |i| Tag.create!(name: "t#{i}") }
N.times do |i|
  a = Author.create!(name: "a#{i}")
  KIDS.times do |j|
    b = Book.create!(author_id: a.id, title: "a#{i} b#{j}", published: j.even?, pages: j * 10, body: "x" * 2000)
    2.times { |s| Review.create!(book_id: b.id, stars: s) }
    Tagging.create!(book_id: b.id, tag_id: tags[j % 5].id)
  end
  Note.create!(notable: i.even? ? a : Book.find_by!(author_id: a.id), text: "n")
end

SHAPES = {
  "has_many, read all"                       => -> { Author.all.map { |a| a.books.map(&:id).sort } },
  "belongs_to"                               => -> { Book.limit(20).map { |b| b.author.name } },
  "polymorphic belongs_to"                   => -> { Note.all.map { |n| [n.notable.class.name, n.notable.id] } },
  "has_many :through"                        => -> { Book.limit(20).map { |b| b.tags.map(&:name).sort } },
  "3 levels deep"                            => -> { Author.all.map { |a| a.books.map { |b| b.reviews.map(&:id).sort } } },
  "children of an eager_load (JOIN) root"    => -> { Author.eager_load(:books).map { |a| a.books.map { |b| b.reviews.map(&:id).sort } } },
  "assoc.size"                               => -> { Author.all.map { |a| a.books.size } },
  "assoc.count"                              => -> { Author.all.map { |a| a.books.count } },
  "assoc.sum(:col)"                          => -> { Author.all.map { |a| a.books.sum(:pages) } },
  "assoc.exists?"                            => -> { Author.all.map { |a| a.books.exists? } },
  "assoc.any?"                               => -> { Author.all.map { |a| a.books.any? } },
  "assoc.pluck(:id)"                         => -> { Author.all.map { |a| a.books.pluck(:id).sort } },
  "assoc.where(...)"                         => -> { Author.all.map { |a| a.books.where(published: true).map(&:id).sort } },
  "assoc.order(...).first"                   => -> { Author.all.map { |a| a.books.order(pages: :desc).first.id } },
  "assoc.find_by(...)"                       => -> { Author.all.map { |a| a.books.find_by(title: "#{a.name} b3").id } },
  "association scope with limit"             => -> { Author.all.map { |a| a.top_books.map(&:id) } },
  "association scope taking the owner"       => -> { Author.all.map { |a| a.own_books.map(&:id).sort } },
  "Model.find_by(id: fk) in a loop"          => -> { Author.all.flat_map { |a| a.books.first(1) }.map { |b| Author.find_by(id: b.author_id).name } },
  "Model.where(fk: id) in a loop"            => -> { Author.all.map { |a| Book.where(author_id: a.id).map(&:id).sort } },
  "records found one by one, then traversed" => -> { Author.ids.map { |id| Author.find(id) }.map { |a| a.books.map(&:id).sort } },
  "records back from a cache (Marshal)"      => -> { Marshal.load(Marshal.dump(Author.all.to_a)).map { |a| a.books.map(&:id).sort } },
  "OVERFETCH has_one with order"             => -> { Author.all.map { |a| a.latest_book.id } },
  "OVERFETCH only the first owner is read"   => -> { Author.all.to_a.first.books.map(&:id).sort },
  "OVERFETCH includes nobody reads"          => -> { Author.includes(books: :reviews).map(&:name) },
  "OVERFETCH eager_load nobody reads"        => -> { Author.eager_load(books: :reviews).map(&:name) },
  "write to a sibling's row mid-loop"        => -> {
    books = Book.where(author_id: 1..2).order(:author_id).to_a
    first = books.first.author.name
    Author.where(id: 2).update_all(name: "renamed#{$round}")
    out = [first, books.last.author.name == "renamed#{$round}"]
    Author.where(id: 2).update_all(name: "a1")
    out
  },
  "update! per row"                          => -> { Author.all.map { |a| a.update!(visits: a.visits + 1); a.id } }
}.freeze

def measure
  q = 0
  rows = 0
  s1 = ActiveSupport::Notifications.subscribe("sql.active_record") { |*, p| q += 1 unless %w[SCHEMA TRANSACTION].include?(p[:name]) }
  s2 = ActiveSupport::Notifications.subscribe("instantiation.active_record") { |*, p| rows += p[:record_count] }
  value = yield
  [q, rows, value.hash.nil? ? nil : Digest::SHA256.hexdigest(value.inspect)[0, 8]]
ensure
  ActiveSupport::Notifications.unsubscribe(s1)
  ActiveSupport::Notifications.unsubscribe(s2)
end

# two rounds: "cold" is the first run of a call site, "warm" the second
[1, 2].each do |round|
  $round = round
  SHAPES.each do |name, code|
    puts [round, name, *measure(&code)].join("\t")
  rescue => e
    puts [round, name, "ERR", e.class.name, e.message[0, 90]].join("\t")
  end
end
```
