# Links or HTML in a name or an address are spam: the customer confirmation
# e-mail repeats them, so a bot could use a form to mail scam links to anyone
# from our domain. A model lists the fields people type with
# `rejects_links_in :first_name, ...`.
module RejectsLinks
  extend ActiveSupport::Concern

  LINK = %r{https?://|www\.|<\s*/?\s*[a-z]|\[url}i

  def self.link?(text) = text.to_s.match?(LINK)

  class_methods do
    def rejects_links_in(*fields)
      validate do
        if fields.any? { |field| RejectsLinks.link?(public_send(field)) }
          errors.add(:base, :links, message: I18n.t("security.links_not_allowed"))
        end
      end
    end
  end
end
