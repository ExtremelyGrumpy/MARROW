extends Node
## Global signal bus. Systems emit, UI listens.

signal gold_changed(v)
signal marrow_changed(v)
signal xp_changed(xp_bank, level)
signal announce(text, sub)
signal multikill(text)
signal shake(amount)
signal round_started(n)
signal round_cleared(n)
signal shop_opened()
signal shop_closed()
signal run_ended(victory)
signal boss_spawned(boss)
signal boss_gone()
