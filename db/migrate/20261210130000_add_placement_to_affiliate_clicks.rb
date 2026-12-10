# Which box on the page got the click (data-placement), so the growth loop can keep, cut or move each box.
class AddPlacementToAffiliateClicks < ActiveRecord::Migration[8.1]
  def change
    add_column :affiliate_clicks, :placement, :string
    add_index :affiliate_clicks, [ :placement, :created_at ]
  end
end
