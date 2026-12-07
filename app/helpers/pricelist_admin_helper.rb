# Selects in Admin > Ceník.
module PricelistAdminHelper
  # eshop: the e-shop's stock for the row (true/false), or nil when the row
  # isn't in the e-shop (then it can't follow it).
  def availability_options(eshop)
    options = [["Dostupné", "1"], ["Nedostupné", "0"]]
    return options if eshop.nil?

    [["Podle e-shopu (#{eshop ? 'skladem' : 'není skladem'})", "eshop"]] + options
  end

  def hardness_options
    [["—", ""], ["Tvrdé", "hard"], ["Měkké", "soft"]]
  end
end
