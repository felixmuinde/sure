# frozen_string_literal: true

require "swagger_helper"

RSpec.describe "API V1 My Account", type: :request do
  let(:family) { Family.create!(name: "API Family") }
  let(:user) do
    family.users.create!(
      email: "my-account-api@example.com",
      password: "password123"
    )
  end
  let(:api_key) do
    key = ApiKey.generate_secure_key
    ApiKey.create!(user: user, name: "API Docs Key", key: key, scopes: %w[read], source: "web")
  end
  let(:"X-Api-Key") { api_key.plain_key }

  path "/api/v1/my_account" do
    get "Retrieve the signed-in student's ISA account summary" do
      tags "My Account"
      security [ { apiKeyAuth: [] } ]
      produces "application/json"

      response "200", "student account returned" do
        schema "$ref" => "#/components/schemas/StudentAccount"
        run_test! skip: "Documentation only; behavior covered by Minitest"
      end

      response "404", "no ISA record found for this account" do
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! skip: "Documentation only; behavior covered by Minitest"
      end

      response "502", "upstream data service error" do
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! skip: "Documentation only; behavior covered by Minitest"
      end

      response "503", "student account data is not configured" do
        schema "$ref" => "#/components/schemas/ErrorResponse"
        run_test! skip: "Documentation only; behavior covered by Minitest"
      end
    end
  end
end
