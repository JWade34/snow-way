require "test_helper"

class MexicoPageTest < ActionDispatch::IntegrationTest
  test "Spanish page for skiers flying from Mexico lists nonstop routes with sources" do
    get "/esquiar-desde-mexico"
    assert_response :success
    assert_select "html[lang=es]"
    assert_select "h1", /Esquiar en Colorado/
    MexicoSki.routes.each { |r| assert_includes response.body, r["source"] }
    assert_includes response.body, "Preguntas frecuentes"
  end

  test "every route names airports the page knows" do
    MexicoSki.routes.each do |r|
      assert MexicoSki.data["airports"].key?(r["from"]), r["from"]
      assert MexicoSki::GATEWAYS.key?(r["to"]), r["to"]
      assert r["temporada"].present?
    end
  end
end
