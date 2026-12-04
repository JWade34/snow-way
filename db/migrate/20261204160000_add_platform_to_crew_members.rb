class AddPlatformToCrewMembers < ActiveRecord::Migration[8.1]
  def change
    add_column :crew_members, :platform, :string
  end
end
