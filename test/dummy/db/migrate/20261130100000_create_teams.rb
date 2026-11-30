# A group of users, whose signals its members' pages get (Signum.config.groups)
class CreateTeams < ActiveRecord::Migration[7.1]
  def change
    create_table :teams, id: :uuid do |t|
      t.string :name

      t.timestamps
    end
  end
end
