import Foundation
import UIKit
import Display
import AsyncDisplayKit
import SwiftSignalKit
import TelegramCore
import TelegramPresentationData
import TelegramUIPreferences
import AccountContext
import UndoUI

// exteraGram port: profile rows added by the port.

/// EXT-104: the peer's ID in Telegram API or Bot API form.
/// Bot API form: users as is, channels and supergroups as -100<id>, legacy groups as -<id>.
func exteraBotApiPeerId(_ peer: EnginePeer) -> Int64 {
    let rawId = peer.id.id._internalGetInt64Value()
    switch peer {
    case .channel:
        return -(1_000_000_000_000 + rawId)
    case .legacyGroup:
        return -rawId
    default:
        return rawId
    }
}

/// EXT-104: the datacenter of the peer, as far as the client can tell: the DC that stores its profile photo.
/// A peer without a photo has no known DC (the label then reads just "ID"), the same rule as exteraGram.
private func exteraPeerDatacenterId(_ peer: EnginePeer) -> Int32? {
    if let resource = peer.smallProfileImage?.resource as? CloudPeerPhotoSizeMediaResource {
        return Int32(resource.datacenterId)
    }
    return nil
}

/// EXT-104: link to the peer by its ID, copied by the row's context action.
private func exteraPeerIdLink(_ peer: EnginePeer) -> String? {
    let rawId = peer.id.id._internalGetInt64Value()
    switch peer {
    case .user:
        return "tg://user?id=\(rawId)"
    case .channel:
        return "https://t.me/c/\(rawId)/"
    default:
        return nil
    }
}

private let exteraPeerIdItemId = 90_000

/// EXT-104: "ID" row of a profile. Tap copies the ID, the context action copies a link to the peer.
func exteraPeerIdItem(peer: EnginePeer, presentationData: PresentationData, interaction: PeerInfoInteraction) -> PeerInfoScreenItem? {
    let mode = ExteraSettingsStore.current.showIdAndDc
    let idValue: Int64
    switch mode {
    case .hidden:
        return nil
    case .telegramApi:
        idValue = peer.id.id._internalGetInt64Value()
    case .botApi:
        idValue = exteraBotApiPeerId(peer)
    }
    let idString = "\(idValue)"

    let label: String
    if let datacenterId = exteraPeerDatacenterId(peer) {
        label = "ID · " + presentationData.strings.extera.datacenter(datacenterId)
    } else {
        label = "ID"
    }

    let copy: (String, String) -> Void = { string, toastText in
        UIPasteboard.general.string = string
        guard let controller = interaction.getController() else {
            return
        }
        controller.present(UndoOverlayController(presentationData: presentationData, content: .copy(text: toastText), elevatedLayout: false, action: { _ in
            return false
        }), in: .current)
    }

    return PeerInfoScreenLabeledValueItem(id: exteraPeerIdItemId, label: label, text: idString, textColor: .primary, action: { _, _ in
        copy(idString, presentationData.strings.extera.idCopied)
    }, longTapAction: nil, contextAction: { _, _, _ in
        if let link = exteraPeerIdLink(peer) {
            copy(link, presentationData.strings.extera.idLinkCopied)
        } else {
            copy(idString, presentationData.strings.extera.idCopied)
        }
    }, requestLayout: { animated in
        interaction.requestLayout(animated)
    })
}
