# The seeds start by deleting the catalogue, price list, promos and the rest.
# On the live site that would wipe everything the admin has edited, so they
# only run on an empty production database (or with FORCE_SEED=1).
if Rails.env.production? && (Product.exists? || CatalogProduct.exists?) && ENV["FORCE_SEED"] != "1"
  abort "The production database already has content; refusing to re-seed. Set FORCE_SEED=1 to wipe it and seed anyway."
end

puts "Clearing old records..."
Product.destroy_all

puts "Creating Sortiment Products..."
Product.create([
                 { title: "Palivové dřevo", text: "Velikosti a druh podle volby zákazníka", image: "sortiment/palivove-drevo.webp", link: "/sortiment/palivove-drevo",
                   title_de: "Brennholz", text_de: "Größe und Holzart nach Kundenwunsch" },
                 { title: "Stavební řezivo", text: "Hranoly, fošny, střešní latě, prkna", image: "sortiment/stavebni-rezivo.webp", link: "/sortiment/stavebni-rezivo",
                   title_de: "Bauschnittholz", text_de: "Kanthölzer, Bohlen, Dachlatten, Bretter" },
                 { title: "Truhlářské řezivo", text: "Prkna, fošny", image: "sortiment/truhlarske-rezivo.webp", link: "/sortiment/truhlarske-rezivo",
                   title_de: "Tischlerholz", text_de: "Bretter, Bohlen" },
                 { title: "Výrobní zbytky", text: "Piliny, hobliny, odřezky, štěpka, prokladky", image: "sortiment/vyrobni-zbytky.webp", link: "/sortiment/vyrobni-zbytky",
                   title_de: "Produktionsreste", text_de: "Sägemehl, Hobelspäne, Abschnitte, Hackschnitzel, Zwischenlagen" },
                 { title: "Okrasné kamenivo", text: "Kamenivo stavební frakce", image: "sortiment/okrasne-kamenivo.webp", link: "/sortiment/okrasne-kamenivo",
                   title_de: "Ziersteine", text_de: "Bauschotter-Körnung" }
               ])

puts "Success! Created #{Product.count} products."

puts "Clearing old price list..."
PricelistItem.destroy_all

puts "Creating new price list..."

PricelistItem.create!([
                        { category: "stavebni", item_name: "Fošny", details: "4m, 5m", price: "9 800 Kč / m<sup>3</sup>", item_name_de: "Bohlen" },
                        { category: "stavebni", item_name: "Prkna (24mm)", details: "4m, 5m", price: "7 000 Kč / m<sup>3</sup>", item_name_de: "Bretter (24mm)" },
                        { category: "stavebni", item_name: "Prkna II. třída (24mm)", details: "4m, 5m", price: "5 000 Kč / m<sup>3</sup>", item_name_de: "Bretter Güteklasse II (24mm)" },
                        { category: "stavebni", item_name: "Střešní latě", details: "4m, 5m", price: "9 800 Kč / m<sup>3</sup>", item_name_de: "Dachlatten" },
                        { category: "stavebni", item_name: "Trámy", details: "4m, 5m", price: "9 800 Kč / m<sup>3</sup>", item_name_de: "Balken" }
                      ])

PricelistItem.create!([
                        { category: "palivove_volne", subcategory: "Jasan / Dub", subcategory_de: "Esche / Eiche", item_name: "1m", price: "1 740 Kč", price_de: "67 €" },
                        { category: "palivove_volne", subcategory: "Jasan / Dub", subcategory_de: "Esche / Eiche", item_name: "50cm", price: "2 030 Kč", price_de: "78 €" },
                        { category: "palivove_volne", subcategory: "Jasan / Dub", subcategory_de: "Esche / Eiche", item_name: "33cm", price: "1 740 Kč", price_de: "67 €" },
                        { category: "palivove_volne", subcategory: "Jasan / Dub", subcategory_de: "Esche / Eiche", item_name: "25cm", price: "1 840 Kč", price_de: "69 €" },

                        { category: "palivove_volne", subcategory: "Buk / Akát", subcategory_de: "Buche / Akazie", item_name: "1m", price: "1 900 Kč", price_de: "74 €" },
                        { category: "palivove_volne", subcategory: "Buk / Akát", subcategory_de: "Buche / Akazie", item_name: "50cm", price: "2 200 Kč", price_de: "84 €" },
                        { category: "palivove_volne", subcategory: "Buk / Akát", subcategory_de: "Buche / Akazie", item_name: "33cm", price: "1 900 Kč", price_de: "74 €" },
                        { category: "palivove_volne", subcategory: "Buk / Akát", subcategory_de: "Buche / Akazie", item_name: "25cm", price: "2 000 Kč", price_de: "72 €" },

                        { category: "palivove_volne", subcategory: "Bříza / Ostatní tvrdé", subcategory_de: "Birke / Sonstiges Hartholz", item_name: "1m", price: "---", price_de: "---" },
                        { category: "palivove_volne", subcategory: "Bříza / Ostatní tvrdé", subcategory_de: "Birke / Sonstiges Hartholz", item_name: "50cm", price: "---", price_de: "---" },
                        { category: "palivove_volne", subcategory: "Bříza / Ostatní tvrdé", subcategory_de: "Birke / Sonstiges Hartholz", item_name: "33cm", price: "---", price_de: "---" },
                        { category: "palivove_volne", subcategory: "Bříza / Ostatní tvrdé", subcategory_de: "Birke / Sonstiges Hartholz", item_name: "25cm", price: "---", price_de: "---" },

                        { category: "palivove_volne", subcategory: "Smrk / Borovice / Modřín", subcategory_de: "Fichte / Kiefer / Lärche", item_name: "1m", price: "1 320 Kč", price_de: "54 €" },
                        { category: "palivove_volne", subcategory: "Smrk / Borovice / Modřín", subcategory_de: "Fichte / Kiefer / Lärche", item_name: "50cm", price: "1 510 Kč", price_de: "58 €" },
                        { category: "palivove_volne", subcategory: "Smrk / Borovice / Modřín", subcategory_de: "Fichte / Kiefer / Lärche", item_name: "33cm", price: "1 260 Kč", price_de: "54 €" },
                        { category: "palivove_volne", subcategory: "Smrk / Borovice / Modřín", subcategory_de: "Fichte / Kiefer / Lärche", item_name: "25cm", price: "1 370 Kč", price_de: "54 €" }
                      ])

PricelistItem.create!([
                        { category: "palivove_skladane", subcategory: "Jasan / Dub", subcategory_de: "Esche / Eiche", item_name: "50cm", price: "2 525 Kč", price_de: "97,30 €" },
                        { category: "palivove_skladane", subcategory: "Jasan / Dub", subcategory_de: "Esche / Eiche", item_name: "33cm", price: "2 525 Kč", price_de: "97,30 €" },
                        { category: "palivove_skladane", subcategory: "Jasan / Dub", subcategory_de: "Esche / Eiche", item_name: "25cm", price: "2 625 Kč", price_de: "102,20 €" },

                        { category: "palivove_skladane", subcategory: "Buk / Akát", subcategory_de: "Buche / Akazie", item_name: "50cm", price: "2 675 Kč", price_de: "103,00 €" },
                        { category: "palivove_skladane", subcategory: "Buk / Akát", subcategory_de: "Buche / Akazie", item_name: "33cm", price: "2 675 Kč", price_de: "103,00 €" },
                        { category: "palivove_skladane", subcategory: "Buk / Akát", subcategory_de: "Buche / Akazie", item_name: "25cm", price: "2 775 Kč", price_de: "107,00 €" },

                        { category: "palivove_skladane", subcategory: "Smrk", subcategory_de: "Fichte", item_name: "50cm", price: "2 125 Kč", price_de: "81,00 €" },
                        { category: "palivove_skladane", subcategory: "Smrk", subcategory_de: "Fichte", item_name: "33cm", price: "2 125 Kč", price_de: "81,00 €" },
                        { category: "palivove_skladane", subcategory: "Smrk", subcategory_de: "Fichte", item_name: "25cm", price: "2 225 Kč", price_de: "85,60 €" }
                      ])

PricelistItem.create!([
                        { category: "zbytky", item_name: "Tvrdé dřevo - Odkory na topení", price: "2 000 Kč", item_name_de: "Hartholz - Rindenreste zum Heizen" },
                        { category: "zbytky", item_name: "Měkké dřevo - Odkory na topení", price: "1 100 Kč", item_name_de: "Weichholz - Rindenreste zum Heizen" },
                        { category: "zbytky", item_name: "Piliny", price: "450 Kč", item_name_de: "Sägemehl" },
                        { category: "zbytky", item_name: "Tvrdé dřevo - Štěpka", price: "800 Kč", item_name_de: "Hartholz - Hackschnitzel" },
                        { category: "zbytky", item_name: "Měkké dřevo - Štěpka", price: "700 Kč", item_name_de: "Weichholz - Hackschnitzel" }
                      ])

PricelistItem.create!(category: "kamenivo", item_name: "Kamenivo", price: "1 Kč / 1 kg", item_name_de: "Ziersteine")

PricelistItem.create!([
                        { category: "sluzby", item_name: "Doprava", price: "40 Kč / km", item_name_de: "Lieferung", delivery_rate: true },
                        { category: "sluzby", item_name: "Impregnace", price: "500 Kč", item_name_de: "Imprägnierung" },
                        { category: "sluzby", item_name: "Pořez / Prodej kulatiny", price: "Po domluvě", item_name_de: "Sägen / Verkauf von Rundholz", price_de: "Nach Vereinbarung" },
                        { category: "sluzby", item_name: "Hoblování", price: "1 strana = 750 Kč / m<sup>3</sup>", item_name_de: "Hobeln", price_de: "1 Seite = 750 Kč / m<sup>3</sup>" }
                      ])

puts "Price list was successfully imported!"

puts "Clearing old promos..."
Promo.destroy_all

def attach_seed_image!(record, relative_path)
  full_path = Rails.root.join("app/assets/images", relative_path)
  record.image.attach(io: File.open(full_path), filename: File.basename(full_path))
end

puts "Creating Hero Promos..."
promo1 = Promo.create!(
  title: "PALIVOVÉ DŘEVO – AKÁT 32 CM",
  feature_1: "Vysoká výhřevnost",
  feature_2: "Skladem ihned",
  feature_3: "Rychlé dodání",
  price: "od 1500 / 1 PRMS",
  link: "/eshop/akat",
  title_de: "BRENNHOLZ – AKAZIE 32 CM",
  feature_1_de: "Hoher Heizwert",
  feature_2_de: "Sofort auf Lager",
  feature_3_de: "Schnelle Lieferung",
  price_de: "ab 1500 / 1 Rm"
)
attach_seed_image!(promo1, "akcni-nabidka-hero.webp")

promo2 = Promo.create!(
  title: "STAVEBNÍ TRÁMY NA MÍRU",
  feature_1: "Přesné rozměry",
  feature_2: "Kvalitní sušené dřevo",
  feature_3: "Výroba na zakázku",
  price: "od 8500 Kč / m³",
  link: "/eshop/tramy",
  title_de: "BAUBALKEN NACH MASS",
  feature_1_de: "Präzise Maße",
  feature_2_de: "Hochwertiges Trockenholz",
  feature_3_de: "Sonderanfertigung",
  price_de: "ab 8500 CZK / m³"
)
attach_seed_image!(promo2, "eshop/tramy.webp")

promo3 = Promo.create!(
  title: "STŘEŠNÍ LATĚ SKLADEM",
  feature_1: "Různé rozměry",
  feature_2: "Ihned k odběru",
  feature_3: "Doprava po celé Moravě",
  price: "od 8500 Kč / m³",
  link: "/eshop/late",
  title_de: "DACHLATTEN AUF LAGER",
  feature_1_de: "Verschiedene Maße",
  feature_2_de: "Sofort abholbereit",
  feature_3_de: "Lieferung in ganz Mähren",
  price_de: "ab 8500 CZK / m³"
)
attach_seed_image!(promo3, "eshop/late.webp")

puts "Promos successfully created!"

puts "Clearing old services..."
Service.destroy_all

puts "Creating services..."
Service.create!([
                  {
                    title: "Cenová kalkulace",
                    content: "Nabízíme nezávaznou cenovou kalkulaci našich výrobků a služeb, která vám pomůže lépe se rozhodnout před nákupem. <br /><br /> Díky přesné ceně předem víte, co vás čeká – bez závazků a bez překvapení.",
                    images: [],
                    button_text: "Ceník kalkulace",
                    button_path: "/kontakt#kalkulace",
                    title_de: "Preiskalkulation",
                    content_de: "Wir bieten eine unverbindliche Preiskalkulation unserer Produkte und Dienstleistungen an, die Ihnen die Kaufentscheidung erleichtert. <br /><br /> Dank des genauen Preises im Voraus wissen Sie, was Sie erwartet – ohne Verpflichtungen und ohne Überraschungen.",
                    button_text_de: "Preisliste Kalkulation"
                  },
                  {
                    title: "Doprava",
                    content: "Na přání vám zpracované výrobky bezpečně doručíme až na místo určení. Rozvážíme palivové dřevo, kulatinu i řezivo – vše dopravíme ihned po výrobě, abyste měli materiál co nejdříve k dispozici. <br /><br />Doba výroby a následná doprava se odvíjí od rozsahu objednávky. O přesném termínu dodání vás vždy informujeme předem. <br /><br />Rozvoz zajišťujeme vlastním vozovým parkem – nákladním vozem MAN TGM 15.250 a soupravou Scania G450 s hydraulickou rukou pro přepravu kulatiny přímo z lesa.",
                    images: ["sluzby/doprava1.webp", "sluzby/doprava2.webp"],
                    button_text: "Ceník dopravy",
                    button_path: "/sluzby#doprava",
                    title_de: "Lieferung",
                    content_de: "Auf Wunsch liefern wir die fertigen Produkte sicher direkt an Ihren Bestimmungsort. Wir liefern Brennholz, Rundholz und Schnittholz – alles wird sofort nach der Fertigung transportiert, damit Sie das Material so schnell wie möglich erhalten. <br /><br />Die Fertigungs- und anschließende Lieferzeit richtet sich nach dem Umfang der Bestellung. Über den genauen Liefertermin informieren wir Sie stets im Voraus. <br /><br />Die Auslieferung erfolgt mit unserem eigenen Fuhrpark – dem LKW MAN TGM 15.250 und dem Scania G450 mit Hydraulikarm für den Transport von Rundholz direkt aus dem Wald.",
                    button_text_de: "Preisliste Lieferung"
                  },
                  {
                    title: "Impregnace",
                    content: "Nabízíme možnost profesionální impregnace vašich dřevěných výrobků, a to pomocí moderní technologie v naší impregnační vaně. Impregnace výrazně prodlužuje životnost dřeva a chrání ho proti vlhkosti, škůdcům i houbám. <br /><br />Na přání zákazníka impregnujeme jakýkoli náš výrobek. Vše provádíme pečlivě a s důrazem na kvalitu výsledné ochrany.",
                    images: ["sluzby/impregnace1.webp", "sluzby/impregnace2.webp"],
                    button_text: "Ceník impregnace",
                    button_path: "/sluzby#impregnace",
                    title_de: "Imprägnierung",
                    content_de: "Wir bieten die professionelle Imprägnierung Ihrer Holzprodukte mittels moderner Technologie in unserer Imprägnierwanne an. Die Imprägnierung verlängert die Lebensdauer des Holzes erheblich und schützt es vor Feuchtigkeit, Schädlingen und Pilzen. <br /><br />Auf Kundenwunsch imprägnieren wir jedes unserer Produkte. Wir arbeiten stets sorgfältig und mit Fokus auf die Qualität des Schutzes.",
                    button_text_de: "Preisliste Imprägnierung"
                  },
                  {
                    title: "Hoblování",
                    content: "Nabízíme možnost ohoblování dřevěného materiálu přesně podle vašich požadavků. Disponujeme výkonnou hoblovačkou s hoblovacím průřezem až 80 cm, která si poradí i s rozměrnějšími kusy.<br><br>Hoblujeme nejčastěji fošny, prkna a hranoly libovolné délky. Zákazník si může určit, která strana bude pohledová, a hloubku úběru. Každý kus zpracováváme pečlivě, s důrazem na kvalitu povrchu a preciznost provedení.",
                    images: ["sluzby/hoblovani1.webp", "sluzby/hoblovani2.webp"],
                    button_text: "Ceník hoblování",
                    button_path: "/sluzby#hoblovani",
                    title_de: "Hobeln",
                    content_de: "Wir bieten das Hobeln von Holzmaterial genau nach Ihren Vorgaben an. Wir verfügen über eine leistungsstarke Hobelmaschine mit einem Hobelquerschnitt bis 80 cm, die auch größere Werkstücke bewältigt.<br><br>Am häufigsten hobeln wir Bohlen, Bretter und Kanthölzer beliebiger Länge. Der Kunde kann bestimmen, welche Seite die Sichtseite sein soll, sowie die Abtragstiefe. Jedes Stück bearbeiten wir sorgfältig, mit Fokus auf Oberflächenqualität und Präzision.",
                    button_text_de: "Preisliste Hobeln"
                  },
                  {
                    title: "Pořez / Prodej kulatiny",
                    content: "Na základě vaší žádosti nabízíme možnost pořezání vaší vlastní kulatiny na míru podle požadovaných rozměrů. Pokud nemáte zájem o další zpracování, je možné kulatinu také jednoduše prodat přímo nám. <br /><br /> Tato služba je ideální pro soukromé vlastníky lesa, malé firmy nebo kohokoli, kdo chce efektivně využít vlastní dřevo bez starostí s technickým vybavením.",
                    images: ["sluzby/kulatina1.webp", "sluzby/kulatina2.webp"],
                    button_text: "Ceník pořezu",
                    button_path: "/sluzby#porez-prodej-kulatiny",
                    title_de: "Sägen / Verkauf von Rundholz",
                    content_de: "Auf Ihren Wunsch bieten wir das Sägen Ihres eigenen Rundholzes nach Maß gemäß den gewünschten Abmessungen an. Wenn Sie an einer weiteren Verarbeitung nicht interessiert sind, können Sie das Rundholz auch einfach direkt an uns verkaufen. <br /><br /> Dieser Service ist ideal für private Waldbesitzer, kleine Unternehmen oder jeden, der sein eigenes Holz effizient nutzen möchte, ohne sich um technische Ausrüstung kümmern zu müssen.",
                    button_text_de: "Preisliste Sägen"
                  }
                ])

puts "Successfully created #{Service.count} services!"

puts "Clearing FAQ..."
FaqItem.destroy_all

puts "Creatng FAQ..."
FaqItem.create!([
                  {
                    title: "Kolik stojí doprava?",
                    content: "Cena dopravy se odvíjí od vzdálenosti a množství objednaného dřeva.\nPo předání adresy a požadovaného množství vám vždy spočítáme přesnou cenu, aby byla pro vás co nejvýhodnější.",
                    image_path: "co-by-vas-mohlo-zajimat/nakladak.webp",
                    title_de: "Was kostet die Lieferung?",
                    content_de: "Der Lieferpreis richtet sich nach Entfernung und bestellter Holzmenge.\nNach Angabe der Adresse und der gewünschten Menge berechnen wir Ihnen stets den genauen Preis, damit er für Sie möglichst günstig ist."
                  },
                  {
                    title: "Scania G450 + HR",
                    content: "1. Výkonná Scania G450 s hydraulickou rukou určená pro profesionální přepravu kulatiny a manipulaci se dřevem přímo v lese i na skladech.\n2. Hydraulický jeřáb umožňuje samostatnou nakládku i vykládku bez potřeby další manipulační techniky, což výrazně urychluje celý proces.",
                    image_path: "co-by-vas-mohlo-zajimat/scania.webp",
                    title_de: "Scania G450 + HR",
                    content_de: "1. Die leistungsstarke Scania G450 mit Hydraulikarm ist für den professionellen Transport von Rundholz und die Handhabung von Holz direkt im Wald und auf Lagerplätzen bestimmt.\n2. Der Hydraulikkran ermöglicht selbstständiges Be- und Entladen ohne zusätzliche Umschlagtechnik, was den gesamten Prozess deutlich beschleunigt."
                  },
                  {
                    title: "MAN TGM 15.250",
                    content: "1. Moderní nákladní vůz MAN určený pro efektivní rozvoz palivového dřeva zákazníkům po celé České republice.\n2. Přeprava 1 až 2 kontejnerů najednou o objemu 5 až 25 m³, což umožňuje rozvoz více objednávek během jedné jízdy.",
                    image_path: "co-by-vas-mohlo-zajimat/man-tgm.webp",
                    title_de: "MAN TGM 15.250",
                    content_de: "1. Moderner MAN-Lastwagen für die effiziente Auslieferung von Brennholz an Kunden in der ganzen Tschechischen Republik.\n2. Transport von 1 bis 2 Containern gleichzeitig mit einem Volumen von 5 bis 25 m³, was die Auslieferung mehrerer Bestellungen in einer Fahrt ermöglicht."
                  }
                ])

puts "Successfully created #{FaqItem.count} FAQ!"

puts "Creating FAQ questions..."
FaqQuestion.destroy_all
FaqCategory.destroy_all
FaqCategory.seed!

load Rails.root.join("db/seeds_catalog.rb")
load Rails.root.join("db/seeds_inquiry_form_options.rb")
load Rails.root.join("db/seeds_reviews.rb")

# VAT by category (Admin > DPH); the live database got these from the
# 20261112120000 migration.
[
  { category: "palivove", prices_include_vat: true, rate_cz: 21, rate_at: 13 },
  { category: "rezivo", prices_include_vat: false, rate_cz: 21, rate_at: 20 },
  { category: "zbytky", prices_include_vat: true, rate_cz: 21, rate_at: 13 },
  { category: "kamenivo", prices_include_vat: true, rate_cz: 21, rate_at: 20 }
].each do |rule|
  VatRule.find_or_create_by!(category: rule[:category]) { |r| r.assign_attributes(rule) }
end
puts "VAT rules: #{VatRule.count}"
