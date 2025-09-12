require 'test_helper'

class Api::V1::TeamsControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = User.create!(name: 'Test User', email: 'user4@example.com', password: 'password')
    post api_v1_session_path, params: { email: @user.email, password: 'password' }
    @token = JSON.parse(response.body)['token']
  end

  test 'should get team index' do
    # Create multiple teams for the user
    team1 = @user.teams.create!(name: 'Team Alpha')
    team2 = @user.teams.create!(name: 'Team Beta')
    
    # Create a team for another user (should not appear in results)
    other_user = User.create!(name: 'Other User', email: 'other@example.com', password: 'password')
    other_user.teams.create!(name: 'Other Team')
    
    get api_v1_teams_path,
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :success
    json = JSON.parse(response.body)
    
    # Should return paginated response with data and meta
    assert json.has_key?('data')
    assert json.has_key?('meta')
    assert_equal 2, json['data'].length
    
    # Verify pagination meta information
    meta = json['meta']
    assert meta.has_key?('current_page')
    assert meta.has_key?('per_page')
    assert meta.has_key?('total_pages')
    assert meta.has_key?('total_count')
    
    # Verify the teams belong to the current user
    team_names = json['data'].map { |team| team['name'] }
    assert_includes team_names, 'Team Alpha'
    assert_includes team_names, 'Team Beta'
    assert_not_includes team_names, 'Other Team'
  end

  test 'should create team' do
    assert_difference('Team.count') do
      post api_v1_teams_path, 
        params: { team: { name: 'team c' } },  # lowercase to test normalization
        headers: { 'Authorization' => "Bearer #{@token}" }
    end
    
    assert_response :created
    json = JSON.parse(response.body)
    assert_equal 'Team C', json['name']  # Name is normalized to titleize
    
    # Verify wallet was created automatically
    team = Team.find(json['id'])
    assert_not_nil team.wallet
  end

  test 'should show team' do
    team = @user.teams.create!(name: 'Team D')
    get api_v1_team_path(team),
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :success
    json = JSON.parse(response.body)
    assert_equal 'Team D', json['name']
    assert_equal team.id, json['id']
  end

  test 'should update team' do
    team = @user.teams.create!(name: 'Original Team')
    
    put api_v1_team_path(team),
      params: { team: { name: 'updated team name' } },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :success
    json = JSON.parse(response.body)
    assert_equal 'Updated Team Name', json['name']  # Name is normalized to titleize
    
    # Verify the team was actually updated in the database
    team.reload
    assert_equal 'Updated Team Name', team.name
  end

  test 'should destroy team' do
    team = @user.teams.create!(name: 'Team To Delete')
    
    assert_difference('Team.count', -1) do
      delete api_v1_team_path(team),
        headers: { 'Authorization' => "Bearer #{@token}" }
    end
    
    assert_response :no_content
    
    # Verify team no longer exists
    assert_raises(ActiveRecord::RecordNotFound) do
      team.reload
    end
  end

  test 'should not create team with invalid parameters' do
    assert_no_difference('Team.count') do
      post api_v1_teams_path,
        params: { team: { name: '' } }, # Empty name should fail validation
        headers: { 'Authorization' => "Bearer #{@token}" }
    end
    
    assert_response :unprocessable_entity
  end

  test 'should not create duplicate team name for same user' do
    @user.teams.create!(name: 'Unique Team')
    
    assert_no_difference('Team.count') do
      post api_v1_teams_path,
        params: { team: { name: 'unique team' } }, # Case insensitive duplicate
        headers: { 'Authorization' => "Bearer #{@token}" }
    end
    
    assert_response :unprocessable_entity
  end

  test 'should not update team with invalid parameters' do
    team = @user.teams.create!(name: 'Valid Team')
    
    put api_v1_team_path(team),
      params: { team: { name: '' } }, # Empty name should fail validation
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :unprocessable_entity
    
    # Verify the team name wasn't changed
    team.reload
    assert_equal 'Valid Team', team.name
  end

  test 'should not show non-existent team' do
    get api_v1_team_path(999999),
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :not_found
  end

  test 'should not update non-existent team' do
    put api_v1_team_path(999999),
      params: { team: { name: 'Updated Name' } },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :not_found
  end

  test 'should not destroy non-existent team' do
    delete api_v1_team_path(999999),
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :not_found
  end

  test 'should not access other users teams' do
    other_user = User.create!(name: 'Other User', email: 'other@example.com', password: 'password')
    other_team = other_user.teams.create!(name: 'Other Team')
    
    # Try to access another user's team
    get api_v1_team_path(other_team),
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :not_found
    
    # Try to update another user's team
    put api_v1_team_path(other_team),
      params: { team: { name: 'Hacked Name' } },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :not_found
    
    # Try to delete another user's team
    delete api_v1_team_path(other_team),
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :not_found
  end

  test 'should support pagination parameters for teams index' do
    # Create multiple teams to test pagination
    15.times do |i|
      @user.teams.create!(name: "Team #{i}")
    end

    # Test with custom page and per_page
    get api_v1_teams_path,
      params: { page: 2, per_page: 5 },
      headers: { 'Authorization' => "Bearer #{@token}" }
    
    assert_response :success
    json = JSON.parse(response.body)
    
    # Verify pagination structure
    assert json.has_key?('data')
    assert json.has_key?('meta')
    assert_equal 5, json['data'].length
    
    meta = json['meta']
    assert_equal 2, meta['current_page']
    assert_equal 5, meta['per_page']
    assert_equal 15, meta['total_count']
    assert_equal 3, meta['total_pages']
    assert_equal 3, meta['next_page']
    assert_equal 1, meta['prev_page']
  end
end
