/* This file is part of the LibreOffice project.
 *
 * This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/.
 */

#pragma once

#include <tools/color.hxx>
#include <vcl/dllapi.h>

namespace vcl
{
class Window;

namespace writer
{
// Backdrop paint replaces the destination alpha instead of blending over it.
inline constexpr Color BackdropClear(ColorAlpha, 0, 1, 0, 0);

VCL_DLLPUBLIC bool hasDesktopAcrylic(const Window& rWindow);
}
}
