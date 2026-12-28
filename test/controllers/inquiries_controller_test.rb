require "test_helper"

class InquiriesControllerTest < ActionDispatch::IntegrationTest
  def valid_params
    {
      form_token: BotTrap.token(1.minute.ago),
      jmeno: "Jana", prijmeni: "Nováková", email: "jana@example.com", telefon: "123456789",
      ulice: "Hlavní", cislo_popisne: "12", mesto: "Brno", psc: "60200", poznamky: "Prosím zavolat předem",
      items: { palivove: { varianta: [ "Sypané" ], druh: [ "Dub" ], delka: [ "1 m" ], mnozstvi: [ "5 PRM" ] } }
    }
  end

  def stavebni_items
    { polozka: [ "Trám" ], delka: [ "6 m" ], vyska: [ "33 cm" ], sirka: [ "33 cm" ], mnozstvi: [ "25" ] }
  end

  test "create saves an inquiry and emails a notification" do
    assert_emails 2 do
      assert_difference -> { Inquiry.count }, 1 do
        post inquiries_path, params: valid_params
      end
    end

    assert_redirected_to objednavka_path(anchor: "kalkulace")
    assert_equal "Děkujeme, poptávku jsme přijali. Ozveme se vám co nejdříve.", flash[:notice]

    inquiry = Inquiry.last
    assert_equal "Jana", inquiry.first_name
    assert_equal "Brno", inquiry.city
    assert_equal({ "palivove" => [ { "varianta" => "Sypané", "druh" => "Dub", "delka" => "1 m", "mnozstvi" => "5 PRM" } ] }, inquiry.items_by_category)
  end

  test "create saves a stavebni inquiry with its own field set" do
    post inquiries_path, params: valid_params.merge(items: { stavebni: stavebni_items })

    inquiry = Inquiry.last
    assert_equal %w[stavebni], inquiry.categories
    assert_equal [ { "polozka" => "Trám", "delka" => "6 m", "vyska" => "33 cm", "sirka" => "33 cm", "mnozstvi" => "25" } ],
                 inquiry.items_by_category["stavebni"]
  end

  test "one inquiry can ask for firewood and lumber together" do
    params = valid_params.deep_merge(items: { stavebni: stavebni_items })

    assert_emails 2 do
      post inquiries_path, params: params
    end

    inquiry = Inquiry.last
    assert_equal %w[palivove stavebni], inquiry.categories
    assert_equal "Palivové dřevo + Stavební řezivo", inquiry.category_labels
    assert_equal "Dub", inquiry.items_by_category["palivove"].first["druh"]
    assert_equal "Trám", inquiry.items_by_category["stavebni"].first["polozka"]

    mail = ActionMailer::Base.deliveries.find { |sent| sent.subject.start_with?("Nová poptávka") }.text_part.body.to_s
    assert_includes mail, "POŽADOVANÉ POLOŽKY – PALIVOVÉ DŘEVO"
    assert_includes mail, "POŽADOVANÉ POLOŽKY – STAVEBNÍ ŘEZIVO"
    assert_includes mail, "Trám | 6 m | 33 cm | 33 cm | 25"
  end

  test "create accepts a freely typed custom value in place of a dropdown selection" do
    params = valid_params.deep_merge(items: { palivove: { varianta: [ "Moje vlastní varianta" ] } })
    post inquiries_path, params: params

    assert_equal "Moje vlastní varianta", Inquiry.last.items_by_category["palivove"].first["varianta"]
  end

  test "an inquiry with no items, or only unknown categories, is refused" do
    assert_no_difference -> { Inquiry.count } do
      post inquiries_path, params: valid_params.except(:items)
      post inquiries_path, params: valid_params.merge(items: { bogus: { druh: [ "Dub" ] } })
    end
    assert_redirected_to objednavka_path(anchor: "kalkulace")
  end

  test "create redirects with an error when required fields are missing" do
    assert_no_difference -> { Inquiry.count } do
      post inquiries_path, params: valid_params.except(:telefon)
    end

    assert_redirected_to objednavka_path(anchor: "kalkulace")
    assert_equal "Poptávku se nepodařilo odeslat. Vyplňte prosím jméno, příjmení, e-mail a telefon.", flash[:alert]
  end

  test "the form lets the customer switch both categories on" do
    get objednavka_path

    assert_select ".toggle-btn[data-target=palivove][aria-pressed=true]"
    assert_select ".toggle-btn[data-target=stavebni][aria-pressed=false]"
    assert_select ".kalkulace-toggles-hint", text: "Můžete vybrat jedno i obojí."
    assert_select "fieldset[data-category=palivove] select[name='items[palivove][druh][]']"
    assert_select "fieldset[data-category=stavebni][disabled] input[name='items[stavebni][mnozstvi][]']"
    assert_select "input[name=kalkulace_category]", count: 0
  end

  test "the customer gets a confirmation with what they asked for" do
    post inquiries_path, params: valid_params

    mail = ActionMailer::Base.deliveries.find { |sent| sent.to == [ "jana@example.com" ] }
    assert_equal "Potvrzení poptávky č. #{Inquiry.last.id} – Pila Derflice", mail.subject
    html = mail.html_part.body.to_s
    assert_includes html, "Dobrý den, Jana,"
    assert_includes html, "Poptáváte – Palivové dřevo"
    assert_includes html, "Dub"
    assert_includes html, "Prosím zavolat předem"
  end

  test "an inquiry from the Austrian site is confirmed in German" do
    post inquiries_path(locale: "at"), params: valid_params

    mail = ActionMailer::Base.deliveries.find { |sent| sent.to == [ "jana@example.com" ] }
    assert_equal "Bestätigung Ihrer Anfrage Nr. #{Inquiry.last.id} – Pila Derflice", mail.subject
    assert_includes mail.html_part.body.to_s, "Ihre Anfrage – Brennholz"
    assert_includes mail.text_part.body.to_s, "Holzart: Dub"
  end

  test "the inquiry is saved even when the confirmation can't be sent" do
    # Mailer actions are reached through method_missing; a singleton method takes over until removed.
    InquiryMailer.define_singleton_method(:customer_confirmation) { |*| raise Net::SMTPFatalError, "nope" }
    assert_difference -> { Inquiry.count }, 1 do
      post inquiries_path, params: valid_params
    end
    assert_redirected_to objednavka_path(anchor: "kalkulace")
  ensure
    InquiryMailer.singleton_class.remove_method(:customer_confirmation) if InquiryMailer.singleton_class.method_defined?(:customer_confirmation, false)
  end

  test "bots get the success message but nothing is saved or sent" do
    bot_posts = [
      valid_params.merge(kontrolni_pole: "https://spam.example"),
      valid_params.except(:form_token),
      valid_params.merge(form_token: "forged"),
      valid_params.merge(form_token: BotTrap.token(Time.current))
    ]
    bot_posts.each do |params|
      assert_no_emails do
        assert_no_difference -> { Inquiry.count } do
          post inquiries_path, params: params
        end
      end
      assert_redirected_to objednavka_path(anchor: "kalkulace")
      assert_equal "Děkujeme, poptávku jsme přijali. Ozveme se vám co nejdříve.", flash[:notice]
    end
  end

  test "links or HTML in a name, address or notes are refused" do
    [
      { jmeno: '* * * <a href="https://myxa.cc/">SCAM SERVICE 24/7</a> * * *' },
      { prijmeni: "SCAM SERVICE 24/7: https://myxa.cc/" },
      { mesto: "www.spam.example" },
      { poznamky: "[url=https://spam.example]x[/url]" }
    ].each do |spam|
      assert_no_emails do
        assert_no_difference -> { Inquiry.count } do
          post inquiries_path, params: valid_params.merge(spam)
        end
      end
      assert_equal "Poptávku se nepodařilo odeslat. Odkazy ani HTML do formuláře prosím nevkládejte.", flash[:alert]
    end
  end

  test "the inquiry form carries the bot trap" do
    get objednavka_path
    assert_select "#kalkulace-form input[name=kontrolni_pole]"
    assert_select "#kalkulace-form input[type=hidden][name=form_token]"
  end
end
