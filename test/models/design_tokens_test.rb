require "test_helper"

class DesignTokensTest < ActiveSupport::TestCase
  test "muted text meets WCAG AA contrast on the panel" do
    css = Rails.root.join("app/assets/stylesheets/tokens.css").read
    muted = css.match(/--muted:\s*(#[0-9a-f]{6})/i).captures.first
    panel = css.match(/--panel:\s*(#[0-9a-f]{6})/i).captures.first

    assert_operator contrast_ratio(muted, panel), :>=, 4.5
  end

  private

  def contrast_ratio(foreground, background)
    light, dark = [ foreground, background ].map { |color| luminance(color) }.sort.reverse
    (light + 0.05) / (dark + 0.05)
  end

  def luminance(color)
    color.delete_prefix("#").scan(/../).map { |channel| channel.to_i(16) / 255.0 }
         .map { |channel| channel <= 0.04045 ? channel / 12.92 : ((channel + 0.055) / 1.055)**2.4 }
         .then { |red, green, blue| 0.2126 * red + 0.7152 * green + 0.0722 * blue }
  end
end
