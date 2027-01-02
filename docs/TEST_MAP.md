# The test map

Written by `tools/test_proof/run.sh <godot> report` (do not edit). On a copy of the game each test was run alone
to see which functions it uses; then each function was broken on purpose, to see whether the tests nearest to it
notice. "Noticed" is the share of the broken ones that made a test fail. When tests fail, `tools/dev.sh why`
goes back from them to the function they point at: of 36 functions broken to try it (2 Jan 2027, run.sh point) it
named the script of 81% and the function itself of 56%; 92% when the function had been changed on the branch.

| Part of the game | Scripts | Functions | A test uses | Noticed when broken |
|---|---|---|---|---|
| The core (Game, Sound, Feedback) | 4 | 211 | 93% | 87% |
| The rules (systems) | 72 | 1317 | 95% | 91% |
| The items | 20 | 172 | 95% | 94% |
| The farm in 3D | 139 | 2120 | 96% | 81% of a sample of 201 |
| The farm's ground | 18 | 227 | 96% | 100% of a sample of 13 |
| The screens | 49 | 701 | 87% | 69% |
| The interface kit | 43 | 456 | 85% | 74% of a sample of 270 |
| The rest | 31 | 436 | 79% | 77% |
| **All** | 376 | 5640 | 92% | 83% of a sample of 3012 |

## The roots: what most other scripts rely on

| Script | Scripts that use it | Functions | A test uses | Noticed when broken |
|---|---|---|---|---|
| autoload/game.gd | 199 | 161 | 96% | 91% |
| scripts/balance.gd | 89 | 12 | 92% | 91% |
| scripts/ui/ui_theme.gd | 76 | 32 | 94% | 67% of a sample of 6 |
| scripts/world3d/model_kit.gd | 66 | 82 | 98% | 100% of a sample of 4 |
| scripts/ui/ui_kit.gd | 60 | 52 | 92% | 90% of a sample of 10 |
| scripts/systems/game_system.gd | 52 | 9 | 100% | 44% |
| scripts/hud.gd | 49 | 70 | 93% | 69% |
| scripts/farm_grid.gd | 48 | 105 | 86% | 80% |
| autoload/feedback.gd | 44 | 13 | 77% | 80% |
| scripts/data_file.gd | 44 | 2 | 100% | 100% |
| scripts/ui/item_icons.gd | 44 | 36 | 94% | 85% |
| scripts/ui/ui_fx.gd | 44 | 27 | 100% | 69% of a sample of 16 |
| scripts/book_panel.gd | 39 | 38 | 84% | 84% |
| scripts/world3d/objects_3d.gd | 34 | 140 | 93% | 67% of a sample of 15 |
| scripts/ui/ui_icon.gd | 32 | 36 | 92% | 57% of a sample of 14 |
| scripts/world3d/animal_3d.gd | 28 | 81 | 99% | 88% of a sample of 8 |
| scripts/release.gd | 27 | 5 | 100% | 60% |
| scripts/world3d/quality.gd | 27 | 22 | 86% | - |
| scripts/world3d/building_fill.gd | 24 | 97 | 94% | 100% of a sample of 6 |
| scripts/world3d/building_spec.gd | 24 | 20 | 100% | 100% of a sample of 3 |

## Blind spots

What no test uses, and what was broken and no test noticed (the most first).

### The core (Game, Sound, Feedback)

- autoload/game.gd: not noticed: _caught_up, _show_absence, _exit_tree, _process, is_occupied, forecast and 8 more; no test uses: _close, debug_add_coins, debug_add_materials, debug_add_bees, debug_level_up, _packs_said and 1 more
- autoload/sound.gd: not noticed: _process, _on_node_added, play, buzz, takes_of, _take_of and 2 more; no test uses: _ready, _warm_on_worker, silence, _exit_tree, bake_all
- autoload/feedback.gd: not noticed: color, floats; no test uses: _ready, hums, rarities
- autoload/start_clock.gd: not noticed: mark, benchmark_wanted

### The rules (systems)

- scripts/systems/rewarded_ads.gd: no test uses: loaded, unit_of, privacy_required, show_privacy, play, ask_consent and 8 more
- scripts/systems/cloud_save.gd: no test uses: begin, _start, sign_in, _on_signed_in, _on_loaded, use_cloud and 3 more
- scripts/systems/wear_system.gd: not noticed: _on_did, _turn_day, _on_object_changed, _grew, _grace_end, repair_count and 2 more; no test uses: repair_short
- scripts/systems/ad_offers.gd: not noticed: next_is_rare, gift_words, out_of_fuel, _done, _roll_day; no test uses: begin_ads, show_privacy_choices
- scripts/systems/build_timers.gd: not noticed: busy, at_work, waiting, share, finish_due, shift_clock
- scripts/systems/crash_watch.gd: not noticed: in_front; no test uses: begin, away, last_log_tail, tail_of, report
- scripts/systems/farm_pass.gd: not noticed: load_from, this_month, turn, theme, share, days_left
- scripts/systems/feed_system.gd: not noticed: feed_name, feed_color, roll_tree, after_collect, liked_best, speed_cut
- scripts/systems/goal_jobs.gd: not noticed: begin, end, affordable_plots, per_day_of, gives_today, _owned_of_kind
- scripts/systems/merge_system.gd: not noticed: load_data, merge_of, best_home, _along, in_sight, shift_clock
- scripts/systems/phone_notices.gd: not noticed: wanted, cancel_all, _scheduler; no test uses: set_wanted, schedule, ask_permission
- scripts/systems/player_system.gd: not noticed: advance, _stands_in_the_way, _stale, _tile, _stand_clear; no test uses: set_kind
- scripts/systems/purchase_system.gd: not noticed: load_data; no test uses: begin_store, buy, _on_connected, _on_details, _on_purchases
- scripts/systems/vehicle_motion.gd: not noticed: dust_colour, smoke_colour, lift, lean, dust_rate, smoke_rate
- scripts/systems/breeding_system.gd: not noticed: _tidy_resting, know_all, soonest; no test uses: buy_father, buy_potions
- scripts/systems/game_system.gd: not noticed: load_data, save_to, load_from, shift_thing, join_homes
- scripts/systems/persistence.gd: not noticed: queue, tick, forget_clock, watch_clock; no test uses: _keep_aside
- scripts/systems/trusted_clock.gd: not noticed: paused, resumed, sync, _next; no test uses: begin
- scripts/systems/analytics.gd: no test uses: begin, crash, _count_session, _log_message
- scripts/systems/order_system.gd: not noticed: shift_clock, ready_count, _breed; no test uses: _bred
- scripts/systems/social_system.gd: not noticed: look_of, sender; no test uses: free_count, post_share
- scripts/systems/update_check.gd: not noticed: begin; no test uses: _ready, apk_url, _package
- scripts/systems/asset_packs.gd: no test uses: begin, source_for, fetch_tuning
- scripts/systems/building_system.gd: not noticed: owned, would_drop, describe
- scripts/systems/landmark_system.gd: not noticed: sale_gate, give_all, shift_clock
- scripts/systems/weather_effects.gd: not noticed: load_data, on, _sets
- scripts/systems/collectibles_system.gd: not noticed: save_to, announce
- scripts/systems/decor_edits.gd: not noticed: load_from, wall
- scripts/systems/mastery_system.gd: not noticed: name_of, colour_of
- scripts/systems/requirements.gd: not noticed: list, first_unmet
- scripts/systems/review_ask.gd: no test uses: begin, _on_level
- scripts/systems/save_check.gd: not noticed: match_shape, _kind
- scripts/systems/vehicle_system.gd: not noticed: advance; no test uses: loose_vehicles
- scripts/systems/adjacency_system.gd: not noticed: load_data
- scripts/systems/barn_storage.gd: not noticed: welcome_words
- scripts/systems/building_specials.gd: not noticed: _born
- scripts/systems/daily_system.gd: not noticed: check_daily_gift
- scripts/systems/field_system.gd: no test uses: next_phase_at
- scripts/systems/finds_system.gd: not noticed: load_data
- scripts/systems/garden_shed_system.gd: not noticed: _tell_shed
- scripts/systems/harvest_drops.gd: not noticed: save_to
- scripts/systems/http_pack_source.gd: no test uses: fetch
- scripts/systems/mystery_system.gd: not noticed: gift_box
- scripts/systems/nurture_system.gd: not noticed: supply_name
- scripts/systems/pack_source.gd: no test uses: fetch
- scripts/systems/vip_system.gd: not noticed: _barn_changed

### The items

- scripts/catalog/vehicle_def.gd: not noticed: max_upgrades, can_rotate; no test uses: job, fuel_per_plot, weight, area
- scripts/catalog/building_def.gd: not noticed: limit_group, can_rotate; no test uses: can_break
- scripts/catalog/linking.gd: not noticed: _load; no test uses: groups
- scripts/catalog/barn_def.gd: not noticed: validate
- scripts/catalog/catalog.gd: not noticed: _fill_merged
- scripts/catalog/crafting_def.gd: no test uses: craft_seconds
- scripts/catalog/decoration_def.gd: no test uses: can_sell
- scripts/catalog/item_def.gd: not noticed: validate
- scripts/catalog/material_def.gd: no test uses: is_basic
- scripts/catalog/young_def.gd: not noticed: can_rotate

### The farm in 3D

- scripts/world3d/objects_3d.gd: not noticed: progress_in, _ripen_view, _stand_yard, dressing_id, bounce; no test uses: _show_standing, remake, make_every_look, _update_line_ghost, _update_row_ghost, _tint and 4 more
- scripts/world3d/perches.gd: no test uses: _bird, _drawn_bird, _fold, _flap, _beat, _from and 2 more
- scripts/world3d/stage_life.gd: not noticed: _follow, splash; no test uses: outing, ground, footing_top, press_footing, _family
- scripts/world3d/building_fill.gd: no test uses: way_clear, _file_head, _head, pond, splash, release_statics
- scripts/world3d/crown_pictures.gd: no test uses: _begin, _studio, _posed, _for_picture, _taken
- scripts/world3d/building_model.gd: not noticed: _plan; no test uses: _crown_tower, _duck_house, _hut
- scripts/world3d/farm_3d.gd: not noticed: _snapped, _knocked; no test uses: _transformed, _brought_back
- scripts/world3d/mesh_builder.gd: not noticed: blade; no test uses: add, cone, _st_quad_smooth
- scripts/world3d/prestige_model.gd: not noticed: _window, _chain, _palisade, _square
- scripts/world3d/rare_sights.gd: no test uses: _look, _show, _pond_light, _wild_gopher
- scripts/world3d/auto_quality.gd: no test uses: _ready, _process, _on_level
- scripts/world3d/easy_light.gd: no test uses: _leave_queue, engine_lit, _own_light
- scripts/world3d/ground_3d.gd: not noticed: _flower_patch; no test uses: _baked, _meadow_mipmapped
- scripts/world3d/home_events.gd: no test uses: cast, _run_own, _pick
- scripts/world3d/poultry_kit.gd: not noticed: _flume, _boulder, _bead
- scripts/world3d/quality.gd: no test uses: device_default, try_value, untry
- scripts/world3d/tree_model.gd: not noticed: _trunk_for, _ringed_trunk; no test uses: stands_by_itself
- scripts/world3d/animal_3d.gd: not noticed: _shape; no test uses: _knee
- scripts/world3d/coat_look.gd: no test uses: rgb, drop_unused
- scripts/world3d/crop_clock.gd: no test uses: stage_of, next_change
- scripts/world3d/decor_layer.gd: not noticed: pulse, region_of
- scripts/world3d/decor_model.gd: not noticed: _swept; no test uses: build_young
- scripts/world3d/farmer_3d.gd: no test uses: _build_head, _hat_on
- scripts/world3d/instancer.gd: not noticed: clear; no test uses: _forget
- scripts/world3d/model_kit.gd: no test uses: shine_arrays, merge_leaves
- scripts/world3d/painted_crops.gd: not noticed: _ready; no test uses: release_statics
- scripts/world3d/vehicle_run.gd: no test uses: reels, _process
- scripts/world3d/vehicle_runs.gd: no test uses: running, show_run
- scripts/world3d/animal_bones.gd: not noticed: reach
- scripts/world3d/building_dress.gd: no test uses: _keg
- scripts/world3d/building_greens.gd: no test uses: _climber
- scripts/world3d/building_stock.gd: no test uses: _gopher
- scripts/world3d/contact_shades.gd: not noticed: _hide
- scripts/world3d/coop_dress.gd: not noticed: _trim_of
- scripts/world3d/decor_motion.gd: not noticed: swimmer
- scripts/world3d/fireworks_3d.gd: not noticed: _process
- scripts/world3d/hatch_show.gd: not noticed: _facing
- scripts/world3d/home_calls.gd: no test uses: asleep
- scripts/world3d/homestead_kit.gd: no test uses: _gable_sign
- scripts/world3d/link_models.gd: no test uses: release_statics
- scripts/world3d/merge_egg.gd: no test uses: release_statics
- scripts/world3d/painted_bloom.gd: no test uses: release_statics
- scripts/world3d/plots_3d.gd: no test uses: buffer
- scripts/world3d/pond_model.gd: no test uses: release_statics
- scripts/world3d/pond_paths.gd: no test uses: deck_height
- scripts/world3d/rain_fall.gd: not noticed: _fit
- scripts/world3d/savanna_life.gd: not noticed: _wade
- scripts/world3d/sleep_marks.gd: not noticed: _process
- scripts/world3d/snow_drifts.gd: not noticed: _fingerprint
- scripts/world3d/snow_fall.gd: not noticed: _fit
- scripts/world3d/timber_kit.gd: not noticed: _tone
- scripts/world3d/vehicle_model.gd: no test uses: _chassis
- scripts/world3d/wild_bird.gd: no test uses: any_kind
- scripts/world3d/zoo_life.gd: no test uses: cheer

### The farm's ground

- scripts/world/farm_piece.gd: no test uses: _set_lift, drop_in, rise, force_redraw
- scripts/world/overlay_art.gd: no test uses: draw_owner_ground, draw_home_outline, draw_home_highlight, draw_bonus_tag
- scripts/world/object_layer.gd: no test uses: redraw_all
- scripts/world/placement.gd: no test uses: _line_input

### The screens

- scripts/hud/hud_goals.gd: not noticed: build, update, faces, face, share_of, _to_midnight and 19 more; no test uses: _tier_face, point_at_card, pass_points
- scripts/hud.gd: not noticed: top_h, bottom_h, _fit_safe_area, _fill_shapes, _refresh_tutorial, show_message and 14 more; no test uses: seeds_for_plot, zoom_view, pulse, _gem_preview, show_land
- scripts/hud/hud_breeding.gd: not noticed: open, _chosen, _pair_words, _pairs, _wait, _shown_of and 9 more; no test uses: pictures_coming, _fathers_for_sale, _waiting, _tick, _hearts, _beat and 2 more
- scripts/hud/hud_guide.gd: not noticed: current_task, _after_intro, _watch, _point_again, _frame_step, _looking and 7 more; no test uses: _brought_back, _done_up, _show_done
- scripts/hud/hud_tray.gd: not noticed: forget_seed, _process; no test uses: show_for, close, _look, _pick_seed, _button, _on_input and 4 more
- scripts/hud/building_sheet.gd: not noticed: uid, scroll_to_top, make_tall, _say_state, _fit_name, _numbers; no test uses: keyboard_up, _on_collect, _on_move, _build_row, _build_words
- scripts/hud/hud_buildings.gd: not noticed: build_finds_home, finds_card, add_buy_missing, add_pig_pen_info; no test uses: add_shed_info, add_garage_info, add_rust_card, add_rust_lines, build_fuel, add_nursery_info and 1 more
- scripts/hud/hud_books.gd: not noticed: _item_tiles, _prize_of, _set_picture, prize_text, _ribbon_card; no test uses: _held, _open_set, _find_tiles, build_finds, build_collection
- scripts/hud/hud_helpers.gd: not noticed: build, _add_petal; no test uses: open, shut, _shown, unwither_gems, _show_count, _open_fuel and 1 more
- scripts/hud/landmark_page.gd: no test uses: open, build, _line, _box, _picture, _rail and 3 more
- scripts/hud/market_stall.gd: not noticed: _meter, _fresh_in, _price, _detail_picture, _buy_words, _fitted and 1 more; no test uses: _first_card, scene_word
- scripts/hud/hud_moments.gd: not noticed: _exit_tree, _named, _draw_rays, _star, _set_picture, _picture_of and 1 more; no test uses: _later_big
- scripts/hud/pass_track.gd: not noticed: start_where_due, card, waiting, _fade, _draw_rail, _card_box and 1 more; no test uses: claim_all
- scripts/hud/hud_inbox.gd: not noticed: build_inbox, _head, _ids, sentence; no test uses: words_of, _who, _take
- scripts/hud/hud_login.gd: not noticed: _exit_tree, _ready, _vip_of, _tile_wide, _set_vip, _breathe
- scripts/hud/hud_settings.gd: not noticed: quality_card, sound_card, _weather_button, debug_card, showcase_card; no test uses: build_licences
- scripts/hud/player_badge.gd: not noticed: show_player, star_centre, _set_level, _set_numbers, _draw, _draw_star
- scripts/hud/vip_page.gd: not noticed: _hero, _levels, _earn, _earn_row; no test uses: _perks, _cell
- scripts/hud/hud_side.gd: not noticed: _show_more, _opened_since, show_repair_count, show_inbox_count; no test uses: _show_neighbours
- scripts/hud/pass_page.gd: not noticed: pill, centred, _medal, _foot; no test uses: _bonus
- scripts/hud/hud_barn.gd: not noticed: build_barn_repair, add_grouped; no test uses: add_boosts, build_young
- scripts/hud/hud_bubble.gd: not noticed: _look, action_of, _process, _follow
- scripts/hud/hud_hub.gd: not noticed: _exit_tree, _fit, face_look; no test uses: _frame_lock
- scripts/hud/hud_market.gd: not noticed: grows_in, short_detail; no test uses: build_gems, search_face
- scripts/hud/hud_quests.gd: not noticed: _exit_tree, _tell_guide, kind_of, _shrink
- scripts/hud/hud_top.gd: not noticed: _on_tap, below, show_forecast, farm_name
- scripts/hud/reveal_card.gd: not noticed: _exit_tree; no test uses: _gui_input, _draw_picture, _burst
- scripts/hud/farm_postcard.gd: not noticed: _opens, _lie; no test uses: is_open
- scripts/hud/hud_more.gd: not noticed: hold, holds_any; no test uses: _gui_input
- scripts/hud/hud_repairs.gd: not noticed: _exit_tree, _line, _place
- scripts/hud/merge_page.gd: not noticed: _arrow, _trimmed; no test uses: _tick
- scripts/hud/snow_drift.gd: not noticed: _process, _snowing; no test uses: _busy
- scripts/hud/away_card.gd: not noticed: close, _process
- scripts/hud/hud_ads.gd: not noticed: refresh; no test uses: hideable
- scripts/hud/hud_doors.gd: not noticed: refresh, _show
- scripts/hud/hud_feed.gd: not noticed: _status, add_barn_stock
- scripts/hud/hud_orders.gd: no test uses: _waiting, _tick
- scripts/hud/ask_box.gd: not noticed: _width
- scripts/hud/hud_expand_tag.gd: not noticed: _process
- scripts/hud/hud_reveal.gd: not noticed: _on_level
- scripts/hud/hud_seeds.gd: not noticed: gifts
- scripts/hud/hud_tools.gd: not noticed: _hide_both
- scripts/hud/hud_undo.gd: not noticed: _process

### The interface kit

- scripts/ui/search_bar.gd: not noticed: _field_row; no test uses: searching, search, reapply, _unhandled_input, _later, _apply and 7 more
- scripts/ui/icon_maker.gd: not noticed: _ready, _process, _process_timed, _plant_picture; no test uses: holds, _finish, _develop, _style_next, _show_and_keep, _set_up
- scripts/ui/guide_arrow.gd: not noticed: at_farm, _draw, _shape, _grown, _moved, _draw_spot and 2 more; no test uses: at_card
- scripts/ui/loading_scene.gd: not noticed: soft, _ready, _process, _layer, _now, _draw_paint and 2 more; no test uses: _bird
- scripts/ui/ui_icon.gd: not noticed: knob, draw_glow, _shape, _line, _draw, _wire; no test uses: star_points, _set_struck, release_statics
- scripts/ui/thing_icon.gd: no test uses: _paint, _says, _stick, _thing, _vessel, _bloom and 2 more
- scripts/ui/item_icons.gd: not noticed: sized, sizes_of, _shipped, _finish_saves, release_statics; no test uses: keep_photo, _forget_old
- scripts/ui/item_search.gd: not noticed: rule, _data_kinds, _load; no test uses: on_farm, recent, remember
- scripts/ui/card_list.gd: not noticed: searched, _offer_search, _later_frame; no test uses: words_of_card, bring_into_view
- scripts/ui/page_kit.gd: not noticed: band, strip, middle, corner_count, tr_of
- scripts/ui/ui_fx.gd: not noticed: press_bounce, grow, share_of, _tick_all, _stop
- scripts/ui/ui_kit.gd: not noticed: round_edge; no test uses: touch_rect, ad_round, _tab_picture_room, release_statics
- scripts/ui/card_face.gd: not noticed: _draw_count; no test uses: name_cut, _highlight, release_statics
- scripts/ui/icon_style.gd: no test uses: busy, holds, take, finished
- scripts/ui/progress_ring.gd: not noticed: _width; no test uses: _set_share, _set_words, _draw
- scripts/ui/ui_theme.gd: not noticed: heavy, text_factor_of; no test uses: least_for, pretend_screen
- scripts/ui/mastery_stars.gd: not noticed: paint; no test uses: _draw, _stamp
- scripts/ui/portrait_icon.gd: not noticed: _col, _says, _cap
- scripts/ui/display.gd: not noticed: apply, safe_insets
- scripts/ui/frame_line.gd: not noticed: _draw; no test uses: release_statics
- scripts/ui/gpu_read.gd: no test uses: take, _fall_back
- scripts/ui/icon_frame.gd: no test uses: of, _whole
- scripts/ui/panel_text.gd: not noticed: _settle, squeezed
- scripts/ui/photo_slider.gd: not noticed: _drag_to; no test uses: _gui_input
- scripts/ui/confetti.gd: not noticed: burst
- scripts/ui/finger_button.gd: no test uses: _has_point
- scripts/ui/finger_check.gd: no test uses: _has_point
- scripts/ui/finger_link.gd: no test uses: _has_point
- scripts/ui/late_cards.gd: not noticed: begin
- scripts/ui/loading_cover.gd: not noticed: cover
- scripts/ui/online_gate.gd: not noticed: check
- scripts/ui/rosette.gd: not noticed: middle
- scripts/ui/sky_band.gd: not noticed: _draw
- scripts/ui/spotlight.gd: no test uses: _light_later
- scripts/ui/ui_svg.gd: no test uses: release_statics

### The rest

- scripts/farm_grid.gd: not noticed: _reward, _on_object_changed, overlay_shows, draw_overlay_on, _draw_placing, fitting_homes and 12 more; no test uses: redraw_world, top_of_f, _gather_over, _tell_getting_ready, _carry_when_read, start_placing_stored and 9 more
- scripts/debug/load_benchmark.gd: no test uses: start_mark, wanted, start, _run, pipelines, pipelines_made and 18 more
- scripts/main.gd: not noticed: _finish, _farm_name, _hide_2d, go_to_kind, _travel_to, _set_zoom_limits and 3 more; no test uses: _on_farm_opened, show_item_on_farm, _on_struck, go_to_next_ready, _back, _two_finger_distance and 2 more
- scripts/phone_speed.gd: not noticed: start_in, ask_again; no test uses: reads_times, _ready, _exit_tree, ask, _process, _look and 4 more
- scripts/book_panel.gd: not noticed: _exit_tree, _on_screen_changed, _build_tab_bar, set_live, needs_list; no test uses: open_tabs, show_tab, scroll_to_top, _show_page, _just_opened, _on_backdrop_input
- scripts/debug/scene_player.gd: no test uses: _tree, camera, view, play, _place, frames_of and 1 more
- scripts/fx/fx_layer.gd: not noticed: _ready, coins, xp, _spray, _process, _draw; no test uses: _bezier
- scripts/debug/look_tries.gd: no test uses: run, _saves, _at, _light_all, _put_back, _materials
- scripts/debug/perf_readout.gd: not noticed: start, stop, show_in, _watch_hitch; no test uses: _top_parts
- scripts/debug/showcase_farm.gd: not noticed: fill, _link_runs, opening_weather; no test uses: homes, fill_storage
- scripts/fx/world_fx.gd: not noticed: _ready, _initial_ramp, burst; no test uses: release_statics
- scripts/social/neighbour_transport.gd: no test uses: roster, look_of, incoming, answers_for
- scripts/soundscape.gd: not noticed: _exit_tree, _process, has_place, _on_track_done
- scripts/cloud_shadows.gd: not noticed: _ready, _process, _draw
- scripts/night_glow.gd: not noticed: _ready, _draw_glow; no test uses: _process
- scripts/balance.gd: not noticed: keys; no test uses: reload
- scripts/frame_clock.gd: not noticed: _after_deferred; no test uses: _on_pre_draw
- scripts/release.gd: not noticed: balance, _load
- scripts/season.gd: not noticed: regions, set_region
- scripts/sky.gd: not noticed: _process, _draw_sky
- scripts/social/simulated_neighbours.gd: not noticed: look_of, _shuffle
- scripts/sprite_bank.gd: not noticed: use_default; no test uses: draw
- scripts/debug/load_trace.gd: not noticed: _on_frame
- scripts/grade.gd: not noticed: value
- scripts/level_up_popup.gd: not noticed: _picture
- scripts/weather_layer.gd: no test uses: flash_now
