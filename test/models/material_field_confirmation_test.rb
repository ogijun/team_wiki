require "test_helper"

class MaterialFieldConfirmationTest < ActiveSupport::TestCase
  setup do
    @user = create(:user)
    @material = create(:material, user: @user, url: "https://example.com/original", kind: "web",
                                  title: "元の題", source: "元の出典", published: "1980")
  end

  test "only the entity confirmation expires when the url changes" do
    confirm_all

    @material.update!(url: "https://example.com/replacement")

    assert_not_confirmed "entity"
    assert_confirmed %w[kind title source published]
  end

  test "entity confirmation expires when a file is attached" do
    material = Material.create!(user: @user, title: "実体待ち", placeholder_intent: "1")
    material.field_confirmations.create!(field: "entity", confirmed_by: @user)
    file = Rack::Test::UploadedFile.new(Rails.root.join("test/fixtures/files/example-photo.png"), "image/png")

    material.update!(file: file)

    assert_not material.field_confirmations.exists?(field: "entity")
  end

  test "only the kind confirmation expires when kind changes" do
    confirm_all
    @material.update!(kind: "other")
    assert_not_confirmed "kind"
    assert_confirmed %w[entity title source published]
  end

  test "only the title confirmation expires when title changes" do
    confirm_all
    @material.update!(title: "新しい題")
    assert_not_confirmed "title"
    assert_confirmed %w[entity kind source published]
  end

  test "only the source confirmation expires when source changes" do
    confirm_all
    @material.update!(source: "新しい出典")
    assert_not_confirmed "source"
    assert_confirmed %w[entity kind title published]
  end

  test "only the published confirmation expires when published changes" do
    confirm_all
    @material.update!(published: "1981-02")
    assert_not_confirmed "published"
    assert_confirmed %w[entity kind title source]
  end

  test "confirmations remain when an unrelated field changes" do
    confirm_all
    @material.update!(description: "補足")
    assert_confirmed Material::CONFIRMABLE_FIELDS
  end

  private

  def confirm_all
    Material::CONFIRMABLE_FIELDS.each do |field|
      @material.field_confirmations.create!(field: field, confirmed_by: @user)
    end
  end

  def assert_confirmed(fields)
    assert_equal Array(fields).sort, @material.field_confirmations.where(field: fields).pluck(:field).sort
  end

  def assert_not_confirmed(field)
    assert_not @material.field_confirmations.exists?(field: field)
  end
end
