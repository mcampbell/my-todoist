require "spec_helper"

# Plain RSpec, no Rails boot: booting the production env in the suite needs
# APP_HOST and a secret key. A text check on the file covers the settings.
RSpec.describe "config/environments/production.rb" do
  let(:config) { File.read(File.expand_path("../../config/environments/production.rb", __dir__)) }

  it "trusts the TLS-terminating proxy (nginx)" do
    expect(config).to match(/^\s*config\.assume_ssl = true$/)
  end

  it "forces HTTPS, HSTS, and secure cookies" do
    expect(config).to match(/^\s*config\.force_ssl = true$/)
  end

  # HSTS on the apex would otherwise force every *.unixgeek.com site to HTTPS
  # for two years.
  it "keeps HSTS off subdomains" do
    expect(config).to match(/^\s*config\.ssl_options = \{ hsts: \{ subdomains: false \} \}$/)
  end

  it "allows only the APP_HOST host header" do
    expect(config).to match(/^\s*config\.hosts = \[ ENV\.fetch\("APP_HOST"\) \]$/)
  end

  # The text checks above cannot see a boot error (a missing core_ext
  # require, a typo). Boot it for real in a child process, on a scratch DB.
  it "boots" do
    require "open3"
    require "tmpdir"
    root = File.expand_path("../..", __dir__)
    env = { "RAILS_ENV" => "production", "SECRET_KEY_BASE_DUMMY" => "1", "APP_HOST" => "boot.test",
            "DATABASE_URL" => "sqlite3:#{Dir.tmpdir}/boot-check.sqlite3" }
    out, status = Open3.capture2e(env, "bin/rails", "runner", "puts Rails.cache.class", chdir: root)
    expect(status).to be_success, out
    expect(out).to include("ActiveSupport::Cache::MemoryStore")
  end

  # Task rows are fragment-cached. The default file store never evicts, so
  # old row versions would pile up on disk; a capped memory store evicts.
  it "caches in a size-capped memory store" do
    expect(config).to match(/^\s*config\.cache_store = :memory_store, \{ size: \d+\.megabytes \}$/)
  end
end
