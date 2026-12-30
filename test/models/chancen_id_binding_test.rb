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
end
