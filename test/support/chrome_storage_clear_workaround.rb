# Capybara 3.40.0 はテストごとの reset! で、CDP の Storage.clearDataForOrigin に
# origin "*" を渡して全オリジンの cookie / localStorage を消す。Chrome 158 からは
# "*" が "is not a valid URL" で拒否され、すべての system test が teardown で落ちる。
#
# Capybara 側が直るまで、"*" の代わりにテスト用サーバのオリジンを渡し、cookie は
# Network.clearBrowserCookies で全部消す。テストが触るオリジンはこの1つだけなので、
# 消える範囲は元の挙動と変わらない。Capybara を上げたら、この回避が要るか確かめて消す。
require "capybara/selenium/driver"
require "capybara/selenium/driver_specializations/chrome_driver"

module ChromeStorageClearWorkaround
  private

  def execute_cdp(cmd, params = {})
    return super unless cmd == "Storage.clearDataForOrigin" && params[:origin] == "*"

    super("Network.clearBrowserCookies")
    origin = Capybara.current_session.server&.base_url
    super(cmd, params.merge(origin: origin)) if origin
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeStorageClearWorkaround)
