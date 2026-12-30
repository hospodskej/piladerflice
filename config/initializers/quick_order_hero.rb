# The home page's new hero with the quick order (home/_hero_quick) is shown in
# development and tests while it's being finished; the live site keeps the
# previous one (home/_hero_classic) until it's approved. Then set this to
# true everywhere and delete the old hero.
Rails.application.config.x.quick_order_hero = !Rails.env.production?
