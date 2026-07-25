import UserNotifications
import UIKit

/// Notification Service Extension for rich notifications.
///
/// This extension intercepts incoming push notifications and
/// downloads the image specified in the `image_url` payload field.
/// The image is attached to the notification and displayed as a
/// rich notification on the lock screen and notification center.
///
/// The extension is invoked by iOS when a push notification with
/// `mutable-content: 1` is received. The extension has a limited
/// time budget (approximately 30 seconds) to process the
/// notification.
class NotificationService: UNNotificationServiceExtension {

    var contentHandler: ((UNNotificationContent) -> Void)?
    var bestAttemptContent: UNMutableNotificationContent?
    var imageDownloadTask: URLSessionDownloadTask?

    override func didReceive(
        _ request: UNNotificationRequest,
        withContentHandler contentHandler:
            @escaping (UNNotificationContent) -> Void
    ) {
        self.contentHandler = contentHandler
        bestAttemptContent = (
            request.content.mutableCopy() as? UNMutableNotificationContent
        )

        guard let bestAttemptContent = bestAttemptContent else {
            contentHandler(request.content)
            return
        }

        // Check for image URL in the payload.
        let userInfo = bestAttemptContent.userInfo
        let imageUrlString = userInfo["image_url"] as? String
            ?? userInfo["image"] as? String

        if let imageUrlString = imageUrlString,
           let imageUrl = URL(string: imageUrlString) {
            // Download the image and attach it to the notification.
            downloadImage(from: imageUrl) { [weak self] localUrl in
                guard let self = self else { return }

                if let localUrl = localUrl {
                    // Create an attachment from the downloaded image.
                    if let attachment = try? UNNotificationAttachment(
                        identifier: "rich_notification_image",
                        url: localUrl,
                        options: [
                            UNNotificationAttachmentOptionsThumbnailHiddenKey: false
                        ]
                    ) {
                        bestAttemptContent.attachments = [attachment]
                    }
                }

                // Add a category identifier for action buttons.
                let notificationType = userInfo["type"] as? String ?? ""
                bestAttemptContent.categoryIdentifier = self.categoryIdentifier(
                    for: notificationType
                )

                // Add a thread identifier for grouping.
                let threadId = userInfo["thread_id"] as? String
                    ?? notificationType
                bestAttemptContent.threadIdentifier = "forgecircle_\(threadId)"

                contentHandler(bestAttemptContent)
            }
        } else {
            // No image — just add the category and thread identifier.
            let notificationType = userInfo["type"] as? String ?? ""
            bestAttemptContent.categoryIdentifier = categoryIdentifier(
                for: notificationType
            )
            bestAttemptContent.threadIdentifier = "forgecircle_\(notificationType)"
            contentHandler(bestAttemptContent)
        }
    }

    override func serviceExtensionTimeWillExpire() {
        // Called just before the extension's time budget expires.
        // Deliver the best attempt content immediately.
        if let contentHandler = contentHandler,
           let bestAttemptContent = bestAttemptContent {
            contentHandler(bestAttemptContent)
        }
    }

    /// Downloads an image from the given URL and returns the local
    /// file URL.
    private func downloadImage(
        from url: URL,
        completion: @escaping (URL?) -> Void
    ) {
        let task = URLSession.shared.downloadTask(with: url) { tempUrl, _, _ in
            guard let tempUrl = tempUrl else {
                completion(nil)
                return
            }

            // Move the downloaded file to a temporary location with
            // the correct file extension.
            let fileManager = FileManager.default
            let tempDir = fileManager.temporaryDirectory
            let destUrl = tempDir.appendingPathComponent(
                "notification_image_\(UUID().uuidString).jpg"
            )

            do {
                try? fileManager.removeItem(at: destUrl)
                try fileManager.moveItem(at: tempUrl, to: destUrl)
                completion(destUrl)
            } catch {
                completion(nil)
            }
        }
        task.resume()
    }

    /// Returns the category identifier for the given notification
    /// type.
    ///
    /// Categories define the action buttons shown on the
    /// notification.
    private func categoryIdentifier(for type: String) -> String {
        switch type {
        case "message":
            return "MESSAGE_CATEGORY"
        case "job_application":
            return "JOB_APPLICATION_CATEGORY"
        case "job_posted":
            return "JOB_POSTED_CATEGORY"
        case "event_reminder":
            return "EVENT_REMINDER_CATEGORY"
        case "event_starting":
            return "EVENT_STARTING_CATEGORY"
        case "group_post":
            return "GROUP_POST_CATEGORY"
        case "group_mention":
            return "GROUP_MENTION_CATEGORY"
        case "admin_announcement":
            return "ADMIN_ANNOUNCEMENT_CATEGORY"
        case "mentorship_request":
            return "MENTORSHIP_REQUEST_CATEGORY"
        case "mentorship_accepted":
            return "MENTORSHIP_ACCEPTED_CATEGORY"
        default:
            return "DEFAULT_CATEGORY"
        }
    }
}
