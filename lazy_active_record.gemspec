# frozen_string_literal: true

require_relative "lib/lazy_active_record/version"

Gem::Specification.new do |spec|
  spec.name    = "lazy_active_record"
  spec.version = LazyActiveRecord::VERSION
  spec.authors = ["developerz.ai"]
  spec.email   = ["admin@developerz.ai"]

  spec.summary     = "Placeholder, does nothing yet. Target: autopilot for Active Record N+1s and overfetching."
  spec.description = "This version only reserves the name. The target is one gem line that batches every N+1 it can " \
                     "and stops loading what nobody reads, on by default, with the same results as plain Rails. " \
                     "The design, research and roadmap are in the repository."
  spec.homepage = "https://github.com/developerz-ai/lazy-active-record"
  spec.license  = "MIT"
  spec.required_ruby_version = ">= 3.2.0"

  spec.metadata["source_code_uri"]       = spec.homepage
  spec.metadata["documentation_uri"]     = "https://developerz-ai.github.io/lazy-active-record/"
  spec.metadata["bug_tracker_uri"]       = "#{spec.homepage}/issues"
  spec.metadata["rubygems_mfa_required"] = "true"

  spec.files = Dir["lib/**/*.rb"] + ["README.md", "LICENSE"]
end
