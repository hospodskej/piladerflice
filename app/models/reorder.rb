# Moves a record one place up (-1) or down (+1) among its siblings (already
# in display order) and renumbers them all, so records sharing a position
# (e.g. the default 0) still move.
module Reorder
  def self.move(siblings, record, direction)
    index = siblings.index(record)
    target = index + direction
    return unless index && target.between?(0, siblings.size - 1)

    siblings[index], siblings[target] = siblings[target], siblings[index]
    record.class.transaction do
      siblings.each_with_index { |sibling, position| sibling.update_column(:position, position) }
    end
  end
end
