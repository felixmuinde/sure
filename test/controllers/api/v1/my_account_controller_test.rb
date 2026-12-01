# frozen_string_literal: true

require "test_helper"

class Api::V1::MyAccountControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:family_admin)

    @user.api_keys.active.destroy_all
    @api_key = ApiKey.create!(
      user: @user,
      name: "Test Read Key",
      scopes: [ "read" ],
      source: "web",
      display_key: "test_read_#{SecureRandom.hex(8)}"
    )

    # The controller short-circuits to service_unavailable unless Metabase is
    # configured; stub the settings so tests exercise the response shape.
    Setting.stubs(:metabase_url).returns("https://metabase.example.com")
    Setting.stubs(:metabase_api_key).returns("mb_test_key")
    Setting.stubs(:metabase_student_question_id).returns("42")
    Setting.stubs(:metabase_email_param).returns("email")
  end

  test "should require authentication" do
    get "/api/v1/my_account"
    assert_response :unauthorized

    assert_equal "unauthorized", JSON.parse(response.body)["error"]
  end

  test "should require read scope" do
    write_only_key = ApiKey.create!(
      user: @user,
      name: "Write Only Key",
      scopes: [ "write" ],
      source: "web",
      display_key: "test_write_#{SecureRandom.hex(8)}"
    )

    get "/api/v1/my_account", headers: api_headers(write_only_key)
    assert_response :forbidden
    assert_equal "insufficient_scope", JSON.parse(response.body)["error"]
  end

  test "returns the student account with populated fields" do
    stub_student_account(
      commitment_fees_paid: 1500.0,
      isa_contract_signed_date: "2024-05-01"
    )

    get "/api/v1/my_account", headers: api_headers(@api_key)
    assert_response :success

    body = JSON.parse(response.body)
    assert_equal @user.email, body["email"]
    assert_equal 12000.0, body["total_financed"]
    assert_equal 3000.0, body["repayments_received"]
    assert_equal 1500.0, body["commitment_fees_paid"]
    assert_equal "2024-05-01", body["isa_contract_signed_date"]
    assert_equal "KES", body["currency"]
  end

  test "serializes an explicit zero distinctly from an omitted value" do
    stub_student_account(commitment_fees_paid: 0.0, isa_contract_signed_date: nil)

    get "/api/v1/my_account", headers: api_headers(@api_key)
    assert_response :success

    body = JSON.parse(response.body)
    assert_equal 0.0, body["commitment_fees_paid"]
    assert_nil body["isa_contract_signed_date"]
  end

  test "serializes unavailable fields as null" do
    stub_student_account(commitment_fees_paid: nil, isa_contract_signed_date: nil)

    get "/api/v1/my_account", headers: api_headers(@api_key)
    assert_response :success

    body = JSON.parse(response.body)
    assert body.key?("commitment_fees_paid")
    assert_nil body["commitment_fees_paid"]
    assert body.key?("isa_contract_signed_date")
    assert_nil body["isa_contract_signed_date"]
  end

  test "returns not_found when no ISA record exists" do
    Provider::MetabaseStudentAccount.any_instance.stubs(:find_by_email).returns(nil)

    get "/api/v1/my_account", headers: api_headers(@api_key)
    assert_response :not_found
    assert_equal "not_found", JSON.parse(response.body)["error"]
  end

  test "returns service_unavailable when Metabase is not configured" do
    Setting.stubs(:metabase_url).returns(nil)

    get "/api/v1/my_account", headers: api_headers(@api_key)
    assert_response :service_unavailable
    assert_equal "service_unavailable", JSON.parse(response.body)["error"]
  end

  test "returns bad_gateway on upstream provider error" do
    Provider::MetabaseStudentAccount.any_instance
      .stubs(:find_by_email)
      .raises(Provider::MetabaseStudentAccount::Error, "boom")

    get "/api/v1/my_account", headers: api_headers(@api_key)
    assert_response :bad_gateway
    assert_equal "upstream_error", JSON.parse(response.body)["error"]
  end

  private

    def stub_student_account(commitment_fees_paid:, isa_contract_signed_date:)
      data = Provider::MetabaseStudentAccount::StudentAccountData.new(
        email:                    @user.email,
        status:                   "ISA Contract Signed",
        total_financed:           12000.0,
        repayments_received:      3000.0,
        commitment_fees_paid:     commitment_fees_paid,
        isa_contract_signed_date: isa_contract_signed_date,
        max_amount:               20000.0,
        installments_paid:        3,
        max_installments:         24,
        currency:                 "KES"
      )

      Provider::MetabaseStudentAccount.any_instance.stubs(:find_by_email).returns(data)
    end
end
