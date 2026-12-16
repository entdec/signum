# frozen_string_literal: true

source "https://rubygems.org"
git_source(:github) { |repo| "https://github.com/#{repo}.git" }
git_source(:entdec) { |repo_name| "git@github.com:entdec/#{repo_name}.git" }

# Declare your gem's dependencies in signum.gemspec.
# Bundler will treat runtime dependencies like base dependencies, and
# development dependencies will be added by default to the :development group.
gemspec

# Declare any dependencies that are still in development here instead of in
# your gemspec. These might include edge Rails or gems from your path or
# Git. Remember to move these dependencies to your gemspec before releasing
# your gem to rubygems.org.

# To use a debugger
# gem 'byebug', group: [:development, :test]

gem "auxilium", "~> 3", entdec: "auxilium"

gem "sprockets-rails"

source "https://rubygems.pkg.github.com/entdec" do
  gem "shipkit"
end

group :development do
  # Serves the dummy app's demo page; WEBrick can't do Action Cable's websockets
  gem "puma"
end
