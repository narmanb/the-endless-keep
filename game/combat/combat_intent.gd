extends RefCounted

# Phase 1 verifies input and feedback. Combat systems can subscribe to the same intent signals.
const ATTACK_NOTICE := "Strike input ready"
const GUARD_NOTICE := "Guard held"
