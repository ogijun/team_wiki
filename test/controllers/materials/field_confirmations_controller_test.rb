require "test_helper"

class Materials::FieldConfirmationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = create(:user)
    @material = create(:material, user: @user, url: "https://example.com/confirmed")
    sign_in_as(@user)
  end

  test "create confirms a field with the current member and responds with turbo stream" do
    assert_difference("MaterialFieldConfirmation.count", 1) do
      post material_field_confirmations_url(@material), params: { field: "title" }, as: :turbo_stream
    end

    confirmation = @material.field_confirmations.find_by!(field: "title")
    assert_equal @user, confirmation.confirmed_by
    assert_response :success
    assert_select "turbo-stream[action=replace][target=?]", "material_#{@material.id}_title_confirmation"
  end

  test "destroy removes the selected confirmation and responds with turbo stream" do
    @material.field_confirmations.create!(field: "source", confirmed_by: @user)

    assert_difference("MaterialFieldConfirmation.count", -1) do
      delete material_field_confirmation_url(@material, "source"), as: :turbo_stream
    end

    assert_response :success
    assert_select "turbo-stream[action=replace][target=?]", "material_#{@material.id}_source_confirmation"
  end

  test "create rejects a field outside the fixed list" do
    assert_no_difference("MaterialFieldConfirmation.count") do
      post material_field_confirmations_url(@material), params: { field: "rights" }
    end
    assert_response :not_found
  end
end
