# The brand is now written SnowWay (one word, like the logo). Title overrides saved in the database still say
# "| Snow Way"; rename them so every page title matches.
class RenameBrandInSeoOverrides < ActiveRecord::Migration[8.1]
  def up
    execute "UPDATE seo_overrides SET title = REPLACE(title, 'Snow Way', 'SnowWay') WHERE title LIKE '%Snow Way%'"
    execute "UPDATE seo_overrides SET description = REPLACE(description, 'Snow Way', 'SnowWay') WHERE description LIKE '%Snow Way%'"
  end

  def down; end
end
