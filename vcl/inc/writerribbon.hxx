/* This file is part of the LibreOffice project.
 *
 * This Source Code Form is subject to the terms of the Mozilla Public
 * License, v. 2.0. If a copy of the MPL was not distributed with this
 * file, You can obtain one at http://mozilla.org/MPL/2.0/.
 */

#pragma once

#include <basegfx/polygon/b2dpolypolygon.hxx>
#include <basegfx/polygon/b2dpolygontools.hxx>
#include <tools/gen.hxx>

#include <algorithm>

namespace vcl::writer
{
// Inset the path half a pixel so its hairline outline stays inside the paint bounds.
inline basegfx::B2DPolyPolygon roundedPath(const tools::Rectangle& rRect, double fRadius)
{
    const basegfx::B2DRectangle aBounds(rRect.Left() + 0.5, rRect.Top() + 0.5,
                                       rRect.Right() + 0.5, rRect.Bottom() + 0.5);
    return basegfx::B2DPolyPolygon(basegfx::utils::createPolygonFromRect(
        aBounds, 2 * fRadius / std::max(1.0, aBounds.getWidth()),
        2 * fRadius / std::max(1.0, aBounds.getHeight())));
}
}
