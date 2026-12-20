require "application_system_test_case"

class MembersResponsiveTest < ApplicationSystemTestCase
  test "メンバー表は狭い画面でページを横溢れさせず表だけスクロールする" do
    admin = create(:user, role: "admin")
    3.times { |index| create(:user, name: "長い名前のメンバー#{index}") }
    admin_roles = Rails.configuration.x.discord.admin_role_ids
    Rails.configuration.x.discord.admin_role_ids = Rails.configuration.x.discord.required_role_ids
    sign_in_through_ui(admin)
    emulate_viewport(375, 667)

    visit users_path

    wrapper = find(".table-scroll")
    assert_operator page.evaluate_script("arguments[0].scrollWidth", wrapper), :>,
      page.evaluate_script("arguments[0].clientWidth", wrapper)
    assert_operator page.evaluate_script("document.documentElement.scrollWidth"), :<=,
      page.evaluate_script("window.innerWidth")
  ensure
    Rails.configuration.x.discord.admin_role_ids = admin_roles
  end

  private

  def emulate_viewport(width, height)
    page.driver.browser.execute_cdp(
      "Emulation.setDeviceMetricsOverride",
      width: width, height: height, deviceScaleFactor: 1, mobile: true
    )
  end
end
