# A replacement, uploaded in Admin > Obrázky na webu, for a picture that is
# built into the pages. The key is the built-in picture's asset path
# ("sortiment/vyrobni-zbytky.webp"); the views ask for pictures by that
# path (ApplicationHelper#site_image) and get the upload when there is one.
class SiteImage < ApplicationRecord
  has_one_attached :image
  include OptimizesUploadedImage

  # The pictures the admin can replace, in groups as they appear on the site.
  # A path used in several places (the Truhlářské řezivo photo) changes everywhere.
  GROUPS = {
    "Hlavní stránka" => {
      "akcni-nabidka.webp" => "Akční nabídka",
      "mapa-doruceni.webp" => "Mapa doručení",
      "co-je-noveho-pic1.webp" => "Co je nového – velká fotka",
      "co-je-noveho-pic2.webp" => "Co je nového – fotka 2",
      "co-je-noveho-pic3.webp" => "Co je nového – fotka 3",
      "o-sobe/nakladak.webp" => "O nás"
    },
    "Sortiment – dlaždice kategorií" => {
      "sortiment/palivove-drevo.webp" => "Palivové dřevo (i dlaždice na hlavní stránce)",
      "sortiment/stavebni-rezivo.webp" => "Stavební řezivo (i dlaždice na hlavní stránce)",
      "sortiment/truhlarske-rezivo.webp" => "Truhlářské řezivo (i na jeho stránce)",
      "sortiment/vyrobni-zbytky.webp" => "Výrobní zbytky (i dlaždice na hlavní stránce)",
      "sortiment/okrasne-kamenivo.webp" => "Okrasné kamenivo"
    },
    "Sortiment – Palivové dřevo" => {
      "sortiment/palivove-drevo1.webp" => "Fotka 1",
      "sortiment/palivove-drevo2.webp" => "Fotka 2",
      "sortiment/palivove-drevo/smrk.webp" => "Druhy dřeva – Smrk",
      "sortiment/palivove-drevo/borovice.webp" => "Druhy dřeva – Borovice",
      "sortiment/palivove-drevo/modrin.webp" => "Druhy dřeva – Modřín",
      "sortiment/palivove-drevo/buk.webp" => "Druhy dřeva – Buk",
      "sortiment/palivove-drevo/habr.webp" => "Druhy dřeva – Habr",
      "sortiment/palivove-drevo/dub.webp" => "Druhy dřeva – Dub",
      "sortiment/palivove-drevo/akat.webp" => "Druhy dřeva – Akát",
      "sortiment/palivove-drevo/jasan.webp" => "Druhy dřeva – Jasan"
    },
    "Sortiment – Stavební řezivo" => {
      "sortiment/tramy1.webp" => "Trámy 1",
      "sortiment/tramy2.webp" => "Trámy 2",
      "sortiment/prkna1.webp" => "Prkna 1",
      "sortiment/prkna2.webp" => "Prkna 2",
      "sortiment/late1.webp" => "Latě 1",
      "sortiment/late2.webp" => "Latě 2",
      "sortiment/fosny1.webp" => "Fošny 1",
      "sortiment/fosny2.webp" => "Fošny 2"
    },
    "Sortiment – Výrobní zbytky a kamenivo" => {
      "sortiment/odrezky1.webp" => "Odřezky 1",
      "sortiment/odrezky2.webp" => "Odřezky 2",
      "sortiment/stepka1.webp" => "Štěpka 1",
      "sortiment/stepka2.webp" => "Štěpka 2",
      "sortiment/piliny1.webp" => "Piliny 1",
      "sortiment/piliny2.webp" => "Piliny 2",
      "sortiment/kamenivo1.webp" => "Okrasné kamenivo"
    },
    "Služby" => {
      "sluzby/doprava1.webp" => "Doprava 1",
      "sluzby/doprava2.webp" => "Doprava 2",
      "sluzby/impregnace1.webp" => "Impregnace 1",
      "sluzby/impregnace2.webp" => "Impregnace 2",
      "sluzby/hoblovani1.webp" => "Hoblování 1",
      "sluzby/hoblovani2.webp" => "Hoblování 2",
      "sluzby/kulatina1.webp" => "Pořez / kulatina 1",
      "sluzby/kulatina2.webp" => "Pořez / kulatina 2"
    },
    "E-shop – karty variant" => {
      "eshop/container.webp" => "Kontejner (karty kontejnerů bez vlastní fotky)",
      "eshop/bedna.webp" => "Bedna (karty beden bez vlastní fotky)"
    },
    "Kontakt a objednávání" => {
      "kontakt/kontakt.webp" => "Fotka na Kontaktu",
      "jak-objednat/drevo.webp" => "Jak objednat – online",
      "jak-objednat/pila.webp" => "Jak objednat – poptávka",
      "eshop/custom-production-banner.webp" => "Výroba na zakázku (banner v e-shopu)"
    }
  }.freeze
  KEYS = GROUPS.values.flat_map(&:keys).freeze

  validates :key, inclusion: { in: KEYS }, uniqueness: true

  # { path => SiteImage } of the uploaded replacements, loaded once per request.
  def self.replacements
    Current.site_images ||= with_attached_image.select { |site_image| site_image.image.attached? }.index_by(&:key)
  end

  def self.label_for(key)
    GROUPS.each_value { |labels| return labels[key] if labels.key?(key) }
    nil
  end
end
