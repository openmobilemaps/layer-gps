/*
 * Copyright (c) 2021 Ubique Innovation AG <https://www.ubique.ch>
 *
 *  This Source Code Form is subject to the terms of the Mozilla Public
 *  License, v. 2.0. If a copy of the MPL was not distributed with this
 *  file, You can obtain one at https://mozilla.org/MPL/2.0/.
 *
 *  SPDX-License-Identifier: MPL-2.0
 */

import Combine
import Foundation
@_exported import LayerGpsSharedModule
import MapCore
import SwiftUI

#if canImport(UIKit)
    import UIKit
#endif

public class MCGpsLayer: NSObject, @unchecked Sendable {
    open private(set) var nativeLayer: MCGpsLayerInterface!

    private var callbackHandler = MCGpsCallbackHandler()

    public var modeDidChangeCallback: ((_ mode: MCGpsMode) -> Void)? {
        didSet {
            callbackHandler.modeDidChangeCallback = modeDidChangeCallback
        }
    }

    public var onClickCallback: ((_ coordinate: MCCoord) -> Void)? {
        didSet {
            callbackHandler.onPointClickCallback = onClickCallback
        }
    }

    public init(
        style: MCGpsStyleInfoInterface = .defaultStyle,
        canAskForPermission: Bool = true,
        nativeLayerProvider: ((MCGpsStyleInfoInterface) -> MCGpsLayerInterface?) = MCGpsLayerInterface.create,
        layerIndex: Int? = nil
    ) {
        nativeLayer = nativeLayerProvider(style)
        self.layerIndex = layerIndex

        super.init()

        nativeLayer.setCallbackHandler(callbackHandler)
    }

    public func setMode(_ mode: MCGpsMode) {
        nativeLayer.setMode(mode)
    }

    public var mode: MCGpsMode {
        nativeLayer.getMode()
    }

    public func asLayerInterface() -> MCLayerInterface? {
        nativeLayer.asLayerInterface()
    }

    public var interface: MCLayerInterface? {
        return nativeLayer?.asLayerInterface()
    }

    public var layerIndex: Int?
}

extension MCGpsLayer: MapLayer, ObservableObject {}

public extension MCGpsStyleInfoInterface {
    static var defaultStyle: MCGpsStyleInfoInterface {

        #if canImport(UIKit)
            guard let pointImage = UIImage(resource: .icGpsPoint).cgImage,
                let pointTexture = try? TextureHolder(pointImage),
                let headingImage = UIImage(resource: .icGpsDirection).cgImage,
                let headingTexture = try? TextureHolder(headingImage)
            else {
                fatalError("gps style assets not found")
            }
        #else
            guard let pointURL = Bundle.module.url(forResource: "ic_gps_point", withExtension: "png"),
                let headingURL = Bundle.module.url(forResource: "ic_gps_direction", withExtension: "png"),
                let pointTexture = try? TextureHolder(pointURL),
                let headingTexture = try? TextureHolder(headingURL)
            else {
                fatalError("gps style assets not found")
            }
        #endif

        guard let style = MCGpsStyleInfoInterface.create(pointTexture, headingTexture: headingTexture, courseTexture: nil, accuracyColor: MCColor(r: 112.0 / 255, g: 173.0 / 255, b: 204.0 / 255, a: 0.2)) else {
            fatalError("style not creatable")
        }

        return style
    }
}

private class MCGpsCallbackHandler: MCGpsLayerCallbackInterface, @unchecked Sendable {
    var modeDidChangeCallback: ((_ mode: MCGpsMode) -> Void)?
    var onPointClickCallback: ((_ coordinate: MCCoord) -> Void)?

    func modeDidChange(_ mode: MCGpsMode) {
        DispatchQueue.main.async {
            self.modeDidChangeCallback?(mode)
        }
    }

    func onPointClick(_ coordinate: MCCoord) {
        DispatchQueue.main.async {
            self.onPointClickCallback?(coordinate)
        }
    }
}
