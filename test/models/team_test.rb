require 'test_helper'

class TeamTest < ActiveSupport::TestCase
  test 'team belongs to user' do
    user = User.create!(name: 'Test User', email: 'user2@example.com', password: 'password')
    team = user.teams.create!(name: 'Team B')
    assert_equal user, team.user
  end

  test 'team requires valid name and user' do
    team = Team.new
    assert_not team.valid?
    assert_includes team.errors[:name], "can't be blank"
    assert_includes team.errors[:user], "must exist"
  end

  test 'team name is normalized' do
    user = User.create!(name: 'Test User', email: 'user3@example.com', password: 'password')
    team = user.teams.create!(name: '  development team  ')
    assert_equal 'Development Team', team.name
  end
end
