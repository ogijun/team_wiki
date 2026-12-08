class Materials::FieldConfirmationsController < ApplicationController
  before_action :set_material
  before_action :set_field

  def create
    @confirmation = @material.field_confirmations.find_or_create_by!(field: @field) do |confirmation|
      confirmation.confirmed_by = Current.user
    end
    respond_to do |format|
      format.turbo_stream { render_confirmation }
      format.html { redirect_to @material }
    end
  end

  def destroy
    @material.field_confirmations.find_by(field: @field)&.destroy!
    @confirmation = nil
    respond_to do |format|
      format.turbo_stream { render_confirmation }
      format.html { redirect_to @material }
    end
  end

  private

  def set_material
    @material = Material.find(params[:material_id])
  end

  def set_field
    @field = params[:field].to_s
    head :not_found unless Material::CONFIRMABLE_FIELDS.include?(@field)
  end

  def render_confirmation
    render turbo_stream: turbo_stream.replace(
      "material_#{@material.id}_#{@field}_confirmation",
      partial: "materials/field_confirmation",
      locals: { material: @material, field: @field, confirmation: @confirmation }
    )
  end
end
