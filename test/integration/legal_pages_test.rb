require "test_helper"

class LegalPagesTest < ActionDispatch::IntegrationTest
  test "terms and delete-my-data pages load and are linked" do
    get terms_path
    assert_response :success
    assert_select "h1", /Terms of service/
    get delete_my_data_path
    assert_response :success
    assert_select "a[href^='mailto:support@snowway.app']"
    get privacy_path
    assert_select "a[href='/delete-my-data']"
    assert_select "footer a[href='/terms']"
  end

  test "data deletion removes signups, crew memberships and email events, and keeps founding payments" do
    resort = Resort.first
    sub = Subscriber.create!(email: "Gone@Example.com", resort: resort)
    crew = Crew.create!(name: "Gone Crew")
    member = crew.members.create!(name: "Sam", member_token: SecureRandom.hex(8), email: "gone@example.com")
    EmailEvent.create!(event: "delivered", subscriber_id: sub.id, occurred_at: Time.current)
    EmailEvent.create!(event: "delivered", crew_member_id: member.id, occurred_at: Time.current)
    FoundingMember.create!(email: "gone@example.com", stripe_session_id: "cs_gone", paid_at: Time.current)

    DataDeletion.delete!(" GONE@example.com ")

    assert_not Subscriber.exists?(sub.id)
    assert_not CrewMember.exists?(member.id)
    assert_equal 0, EmailEvent.where(subscriber_id: sub.id).or(EmailEvent.where(crew_member_id: member.id)).count
    assert FoundingMember.exists?(email: "gone@example.com")
  end
end
