// UNIA MOD: stock Traktor 4.6 CDJ-3000X mapping, unchanged except for its imports.
// The mod rewrites CSI/Common/Pioneer and CSI/Common/CDJ with a different API, so this
// mapping imports untouched copies of the stock 4.6 files (Common/PioneerStock, Common/CDJStock).
import CSI 1.0
import "../Common/PioneerStock"

Mapping {
    id: mapping
    CDJ3000X { name: "surface" }

    DeckSelectionModule { name: "deck_selection"; id: deckSelection }

    MappingPropertyDescriptor { path: "mapping.settings.jogwheel_sensitivity"; type: MappingPropertyDescriptor.Float; value: 100.0; min: 0.0; max: 100.0 }

    Wire { from: DirectPropertyAdapter{ path: "mapping.settings.jogwheel_sensitivity"; input: false }
           to: "surface.jogwheel.sensitivity" }

    CDJ3000XDeck { name:"deck_a"; id: deckA; deck: 1; enabled: deckSelection.selectedDeck === 1 }
    CDJ3000XDeck { name:"deck_b"; id: deckB; deck: 2; enabled: deckSelection.selectedDeck === 2 }
    CDJ3000XDeck { name:"deck_c"; id: deckC; deck: 3; enabled: deckSelection.selectedDeck === 3 }
    CDJ3000XDeck { name:"deck_d"; id: deckD; deck: 4; enabled: deckSelection.selectedDeck === 4 }

} //Mapping
