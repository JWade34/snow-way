class AddHomeResortToCrews < ActiveRecord::Migration[8.1]
  def change
    add_reference :crews, :home_resort, foreign_key: { to_table: :resorts }
  end
end
