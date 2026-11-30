class_name StyledButton
extends RefCounted

## Backwards-compatible alias delegating directly to AnimatedButton so all
## buttons share ECLIPSE styling, luminous hover states, and accessibility support.

enum VariantKind {
	PRIMARY,
	SECONDARY,
	DANGER,
	NAV,
}


static func apply(btn: Button, variant: int = VariantKind.SECONDARY, icon_path: String = "") -> void:
	var mapped := AnimatedButton.VariantKind.SECONDARY
	match variant:
		VariantKind.PRIMARY:
			mapped = AnimatedButton.VariantKind.PRIMARY
		VariantKind.DANGER:
			mapped = AnimatedButton.VariantKind.DANGER
		VariantKind.NAV:
			mapped = AnimatedButton.VariantKind.NAV
	AnimatedButton.apply(btn, mapped, icon_path)
