/* This file is part of the LibreOffice project.
 *
 * This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/.
 */

#pragma once

#include <cstdlib>
#include <vcl/settings.hxx>

namespace vcl::writer
{
struct InteractionPalette
{
    Color hover;
    Color selection;
    Color pressed;
    Color indicator;
};

inline bool usesNeutralInteraction(const StyleSettings& rStyle)
{
    static const bool bEnabled = std::getenv("SAL_WRITER_NEUTRAL_INTERACTION") != nullptr;
    return bEnabled && !rStyle.GetHighContrastMode() && !(rStyle.GetOptions() & StyleSettingsOptions::Mono);
}

inline InteractionPalette interactionPalette(const StyleSettings& rStyle)
{
    if (rStyle.GetWindowColor().IsDark())
        return { Color(0x393939), Color(0x494949), Color(0x565656), Color(0xb9b9b9) };
    return { Color(0xededed), Color(0xdddddd), Color(0xcfcfcf), Color(0x626262) };
}
}
