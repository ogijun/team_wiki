source "https://rubygems.org"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main"
gem "rails", "~> 8.1.4"
# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"
# Use sqlite3 as the database for Active Record
gem "sqlite3", ">= 2.1"
# Use the Puma web server [https://github.com/puma/puma]
gem "puma", ">= 5.0"
# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem "importmap-rails"
# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"
# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"
# Live, auto-updating relative timestamps ("2分前") [https://github.com/basecamp/local_time]
gem "local_time"
# Fetch wrapper with CSRF/Accept handled for Rails [https://github.com/rails/requestjs-rails]
gem "requestjs-rails"
# Build JSON APIs with ease [https://github.com/rails/jbuilder]
gem "jbuilder"

# Use Active Model has_secure_password [https://guides.rubyonrails.org/active_model_basics.html#securepassword]
gem "bcrypt", "~> 3.1.7"

# Discord OAuth login
gem "omniauth-discord"
gem "omniauth-rails_csrf_protection"

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Use the database-backed adapters for Rails.cache, Active Job, and Action Cable
gem "solid_cache"
gem "solid_queue"
gem "solid_cable"

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

# Deploy this application anywhere as a Docker container [https://kamal-deploy.org]
gem "kamal", require: false

# Add HTTP asset caching/compression and X-Sendfile acceleration to Puma [https://github.com/basecamp/thruster/]
gem "thruster", require: false

# Use Active Storage variants [https://guides.rubyonrails.org/active_storage_overview.html#transforming-images]
gem "image_processing", "~> 2.3"
# image_processing 2.x からバックエンドは任意依存。Active Storage の variant は vips で処理する。
gem "ruby-vips", require: false # Active Storage が使うときに読み込む。起動時に libvips を要求しない

# Cloudflare R2 (S3-compatible) for Active Storage in production
gem "aws-sdk-s3", "~> 1.246", require: false

# Pagination
gem "pagy", "~> 9.3"

# Reusable, unit-testable view components
gem "view_component", "~> 4.25"

# Wiki content: GitHub-flavored Markdown rendering and revision diffs
gem "commonmarker", "~> 2.10"
gem "diffy", "~> 3.4"
gem "fuzzy_timestamp", github: "ogijun/fuzzy_timestamp"

group :development, :test do
  # See https://guides.rubyonrails.org/debugging_rails_applications.html#debugging-with-the-debug-gem
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"

  # Load ENV from .env in dev/test (needed for puma-dev which doesn't inherit shell env)
  gem "dotenv-rails"

  # Audits gems for known security defects (use config/bundler-audit.yml to ignore issues)
  gem "bundler-audit", require: false

  # Static analysis for security vulnerabilities [https://brakemanscanner.org/]
  gem "brakeman", require: false

  # Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
  gem "rubocop-rails-omakase", require: false

  # Minitest 専用 cop（assert_equal の引数順・assert_empty/assert_nil 等の idiom 化）
  gem "rubocop-minitest", require: false

  # スレッド安全 cop（単一 Puma の複数スレッド運用向け・可変クラス状態の検出）
  gem "rubocop-thread_safety", require: false

  # DB スキーマの健康診断（欠けた/使われないインデックス・NOT NULL 漏れ・孤児レコード）。
  # 常駐せず rake タスクで走らせて終わる（rake タスク登録のため require は必要）。
  gem "active_record_doctor"
end

group :development do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"

  # ページ左上に表示時間と SQL を常時出す。体感の議論を数字にするため。
  # （railtie でミドルウェアを差し込むので require: false にしない）
  gem "rack-mini-profiler"

  # ローカルで https://tominocle-pre.test を開くための入口 (puma-dev の置き換え)。
  # ホスト名は config/portico.yml。Caddy の入口は dotfiles の portico.nix
  gem "portico", github: "ogijun/portico"
end

group :test do
  # 遅いテストと factory 呼び出し回数の可視化（TEST_PROF_REPORT / FPROF=1 等で起動）。
  gem "test-prof", require: false

  # システムテスト (test/system): ブラウザで主要な導線を通す。
  # ユニットテストだけでは画面が真っ白でも CI が緑になるため。
  gem "capybara"
  gem "selenium-webdriver"
end

gem "litestream", "~> 0.16.1"

gem "pdf-reader", "~> 2.16"

gem "factory_bot_rails", "~> 6.5", groups: [ :development, :test ]

gem "rubocop-migration", "~> 0.9.1", group: :development, require: false
