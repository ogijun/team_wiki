class MaterialFieldConfirmation < ApplicationRecord
  belongs_to :material
  belongs_to :confirmed_by, class_name: "User"

  validates :field, inclusion: { in: Material::CONFIRMABLE_FIELDS }
  validates :field, uniqueness: { scope: :material_id }
end
