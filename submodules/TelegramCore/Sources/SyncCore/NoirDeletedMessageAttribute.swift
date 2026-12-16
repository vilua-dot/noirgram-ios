import Foundation
import Postbox
import SGSimpleSettings

/// Set on a received message that its sender deleted while it was already stored on this device.
public final class NoirDeletedMessageAttribute: MessageAttribute {
    public let date: Int32

    public init(date: Int32) {
        self.date = date
    }

    required public init(decoder: PostboxDecoder) {
        self.date = decoder.decodeInt32ForKey("d", orElse: 0)
    }

    public func encode(_ encoder: PostboxEncoder) {
        encoder.encodeInt32(self.date, forKey: "d")
    }
}

func noirIsMarkedDeleted(transaction: Transaction, id: MessageId) -> Bool {
    guard let message = transaction.getMessage(id) else {
        return false
    }
    return message.attributes.contains(where: { $0 is NoirDeletedMessageAttribute })
}

/// Marks a message instead of letting a server-side deletion remove it. Returns false when it has to be deleted as
/// usual: the setting is off, the message is not stored, is our own, is a service message, or is set to disappear.
func noirKeepDeletedMessage(transaction: Transaction, id: MessageId) -> Bool {
    guard SGSimpleSettings.shared.noirKeepDeleted, id.namespace == Namespaces.Message.Cloud, id.peerId.namespace != Namespaces.Peer.SecretChat else {
        return false
    }
    guard let message = transaction.getMessage(id), message.flags.contains(.Incoming) else {
        return false
    }
    if message.media.contains(where: { $0 is TelegramMediaAction }) {
        return false
    }
    for attribute in message.attributes {
        if attribute is AutoremoveTimeoutMessageAttribute || attribute is AutoclearTimeoutMessageAttribute {
            return false
        }
        if attribute is NoirDeletedMessageAttribute {
            return true
        }
    }
    transaction.updateMessage(id, update: { currentMessage in
        var attributes = currentMessage.attributes
        attributes.append(NoirDeletedMessageAttribute(date: Int32(Date().timeIntervalSince1970)))
        return .update(StoreMessage(id: currentMessage.id, customStableId: nil, globallyUniqueId: currentMessage.globallyUniqueId, groupingKey: currentMessage.groupingKey, threadId: currentMessage.threadId, timestamp: currentMessage.timestamp, flags: StoreMessageFlags(currentMessage.flags), tags: currentMessage.tags, globalTags: currentMessage.globalTags, localTags: currentMessage.localTags, forwardInfo: currentMessage.forwardInfo.flatMap(StoreMessageForwardInfo.init), authorId: currentMessage.author?.id, text: currentMessage.text, attributes: attributes, media: currentMessage.media))
    })
    return true
}
