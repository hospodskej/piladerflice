# Boards (Prkna) are always 24 mm thick; Štěpán sells them 10 cm wide. With
# those dimensions their price per piece is worked out from the ceník like
# the other lumber (PricelistPrice): I. třída from the "Prkna" row, II. třída
# from a new "Prkna II. třída" row at the 5 000 Kč / m³ the variants had.
class PriceBoardsFromPricelist < ActiveRecord::Migration[8.1]
  def up
    boards = CatalogProduct.find_by(key: "prkna")
    return unless boards

    boards.catalog_variants.where(width_mm: nil, height_mm: nil).update_all(width_mm: 100, height_mm: 24)

    generic = PricelistItem.where(category: "stavebni").find { |row| PricelistEshopStock.row_grade(row.item_name, boards.title) == "" }
    has_second = PricelistItem.where(category: "stavebni").any? { |row| PricelistEshopStock.row_grade(row.item_name, boards.title) == "ii" }
    if generic && !has_second && boards.catalog_variants.any? { |variant| PricelistEshopStock.variant_grade(variant) == "ii" }
      second = PricelistItem.create!(category: "stavebni", item_name: "Prkna II. třída (24mm)", details: generic.details,
                                     price: "5 000 Kč / m<sup>3</sup>")
      # right below "Prkna", renumbering the table (its rows may share position 0)
      rows = PricelistItem.where(category: "stavebni").where.not(id: second.id).order(:position, :id).to_a
      rows.insert(rows.index(generic) + 1, second)
      rows.each_with_index { |row, position| row.update_column(:position, position) }
    end

    PricelistPrice.sync!
  end

  def down
  end
end
