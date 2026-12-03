# Every morning: the signup summary for Justin, when there's something in it (see SignupDigest).
class SignupDigestJob < ApplicationJob
  queue_as :default

  def perform
    digest = SignupDigest.new
    GrowthMailer.signup_digest(digest).deliver_now if digest.worth_sending?
  end
end
