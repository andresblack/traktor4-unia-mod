// UNIA MOD: stock Traktor 4.6 CDJ-3000X mapping, unchanged except for its imports.
// The mod rewrites CSI/Common/Pioneer and CSI/Common/CDJ with a different API, so this
// mapping imports untouched copies of the stock 4.6 files (Common/PioneerStock, Common/CDJStock).
import CSI 1.0

import "../Common/PioneerStock"
import "../Common/CDJStock"

Module {
  id: module

  property int deck: 1
  property bool enabled: true

  // Paths
  readonly property string deckSettingsPath: "mapping.settings.deck." + deck
  readonly property string deckPropertiesPath: "mapping.state.deck." + deck

  CDJCommonDeck { name: "common_deck"; deck: module.deck; deckProp: module.deckPropertiesPath; shift: call.value; enabled: module.enabled }
  Wire { from: "surface.display.original_bpm"; to: DirectPropertyAdapter { path: "app.traktor.decks." + module.deck + ".tempo.base_bpm" } }

  BrowserModule { name: "browser"; deck: module.deck; lines: 10; useHeader: true; deckProp: module.deckPropertiesPath; enabled: module.enabled }

  CDJ3000XBeatLoopButtons { name: "beat_loop_buttons"; deck: module.deck; enabled: module.enabled }

  CDJ3000XBeatjumpButtons { name: "beatjump_buttons"; deck: module.deck; shift: call.value; enabled: module.enabled }

  KeyShift { name: "key_shift"; deck: module.deck; enabled: module.enabled }

  MappingPropertyDescriptor { id: call; path: deckPropertiesPath + ".call"; type: MappingPropertyDescriptor.Boolean; value: false }
  Wire { from: "surface.hotcue_delete"; to: HoldPropertyAdapter { path: call.path } enabled: module.enabled }
}
