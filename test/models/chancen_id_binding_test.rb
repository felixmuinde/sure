require "test_helper"

class ChancenIdBindingTest < ActiveSupport::TestCase
  setup do
    @user = users(:family_admin)
  end

  test "normalize strips whitespace and upcases, preserving leading zeros" do
    assert_equal "00CID-9", ChancenIdBinding.normalize("  00cid-9  ")
    assert_nil ChancenIdBinding.normalize("   ")
    assert_nil ChancenIdBinding.normalize(nil)
  end

  test "active_user_for resolves a normalized CID to its user" do
    ChancenIdBinding.create!(user: @user, chancen_id: "CID-100")

    assert_equal @user, ChancenIdBinding.active_user_for("cid-100")
    assert_equal @user, ChancenIdBinding.active_user_for("  CID-100 ")
    assert_nil ChancenIdBinding.active_user_for("unknown")
    assert_nil ChancenIdBinding.active_user_for("")
  end

  test "active_user_for ignores revoked bindings" do
    binding = ChancenIdBinding.create!(user: @user, chancen_id: "CID-100")

    assert_equal @user, ChancenIdBinding.active_user_for("CID-100")

    binding.update!(revoked_at: Time.current)
    assert_nil ChancenIdBinding.active_user_for("CID-100")
  end

  test "a user may hold only one binding" do
    ChancenIdBinding.create!(user: @user, chancen_id: "CID-100")

    duplicate = ChancenIdBinding.new(user: @user, chancen_id: "CID-200")
    assert_not duplicate.valid?
    assert_includes duplicate.errors.attribute_names, :user_id
  end

  test "a CID may bind to only one user" do
    other = users(:family_member)
    ChancenIdBinding.create!(user: @user, chancen_id: "CID-100")

    duplicate = ChancenIdBinding.new(user: other, chancen_id: "CID-100")
    assert_not duplicate.valid?
    assert_includes duplicate.errors.attribute_names, :chancen_id
  end

  test "a revoked CID can be bound to another user, keeping the revoked row" do
    other = users(:family_member)
    mistaken = ChancenIdBinding.bind!(user: @user, chancen_id: "CID-100", source: "test")
    mistaken.revoke!

    ChancenIdBinding.bind!(user: other, chancen_id: "cid-100", source: "test")

    assert_equal other, ChancenIdBinding.active_user_for("CID-100")
    assert mistaken.reload.revoked?
  end

  test "bind! refuses a CID that is active on another user and keeps the current binding" do
    other = users(:family_member)
    ChancenIdBinding.bind!(user: @user, chancen_id: "CID-100", source: "test")
    ChancenIdBinding.bind!(user: other, chancen_id: "CID-200", source: "test")

    assert_raises(ActiveRecord::RecordInvalid) do
      ChancenIdBinding.bind!(user: other, chancen_id: "CID-100", source: "test")
    end

    assert_equal @user, ChancenIdBinding.active_user_for("CID-100")
    assert_equal other, ChancenIdBinding.active_user_for("CID-200")
  end

  test "bind! replaces a user's CID and is a no-op for the same CID" do
    first = ChancenIdBinding.bind!(user: @user, chancen_id: "CID-100", source: "test")
    assert_equal first, ChancenIdBinding.bind!(user: @user, chancen_id: " cid-100 ", source: "test")

    ChancenIdBinding.bind!(user: @user, chancen_id: "CID-200", source: "test")

    assert_nil ChancenIdBinding.active_user_for("CID-100")
    assert_equal @user, ChancenIdBinding.active_user_for("CID-200")
  end

  test "the database rejects a second active binding that skips validation" do
    ChancenIdBinding.create!(user: @user, chancen_id: "CID-100")

    assert_raises(ActiveRecord::RecordNotUnique) do
      ChancenIdBinding.transaction(requires_new: true) do
        ChancenIdBinding.new(user: users(:family_member), chancen_id: "CID-100").save!(validate: false)
      end
    end
  end

  test "destroying a user removes active and revoked bindings" do
    user = User.create!(email: "cid-owner@example.com", password: "Password1!", family: families(:empty))
    ChancenIdBinding.bind!(user: user, chancen_id: "CID-100", source: "test")
    ChancenIdBinding.bind!(user: user, chancen_id: "CID-200", source: "test")

    assert_difference("ChancenIdBinding.count", -2) { user.destroy! }
  end
end
