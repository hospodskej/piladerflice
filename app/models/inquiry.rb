class Inquiry < ApplicationRecord
  validates :first_name, :last_name, :email, :phone, presence: true
  validates :items_snapshot, presence: true
  validate :asks_for_something
  validates :first_name, :last_name, :city, :street, :house_number, :zip, :phone, length: { maximum: 100 }
  validates :email, length: { maximum: 254 }
  validates :notes, length: { maximum: 5000 }
  validate :no_links

  # Links or HTML in a name or an address are spam: the customer confirmation
  # e-mail repeats them, so a bot could use the form to mail scam links to
  # anyone. The notes can't hold HTML or links either.
  LINK = %r{https?://|www\.|<\s*/?\s*[a-z]|\[url}i

  # The rows asked for, per category, in the form's order:
  # { "palivove" => [{ "druh" => "Dub", ... }], "stavebni" => [...] }.
  # Firewood and lumber can be asked for together.
  def items_by_category
    data = JSON.parse(items_snapshot.presence || "{}")
    return {} unless data.is_a?(Hash)

    InquiryFormOption::CATEGORIES.filter_map { |category| [category, data[category]] if data[category].present? }.to_h
  end

  # How many rows were asked for, over all categories.
  def item_count
    items_by_category.values.sum(&:size)
  end

  def categories
    items_by_category.keys
  end

  def category_labels
    categories.map { |category| InquiryFormOption::CATEGORY_LABELS.fetch(category, category) }.join(" + ")
  end

  def full_name
    "#{first_name} #{last_name}".strip
  end

  def full_address
    [
      [street, house_number].compact_blank.join(" "),
      [zip, city].compact_blank.join(" ")
    ].compact_blank.join(", ")
  end

  private

  def no_links
    texts = [first_name, last_name, phone, street, house_number, city, zip, notes]
    errors.add(:base, :links) if texts.any? { |text| text.to_s.match?(LINK) }
  end

  def asks_for_something
    errors.add(:items_snapshot, :blank) if items_by_category.empty?
  end
end
