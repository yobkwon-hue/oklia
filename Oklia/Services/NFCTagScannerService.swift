import Foundation
#if canImport(CoreNFC)
import CoreNFC
#endif

@MainActor
final class NFCTagScannerService: NSObject, ObservableObject {
    @Published private(set) var isScanning: Bool = false

    private var completionHandler: ((String?) -> Void)?

    #if canImport(CoreNFC)
    private var readerSession: NFCTagReaderSession?
    #endif

    var isHardwareAvailable: Bool {
        #if canImport(CoreNFC)
        return NFCTagReaderSession.readingAvailable
        #else
        return false
        #endif
    }

    func beginSixtySecondScan(alertMessage: String, completion: @escaping (String?) -> Void) {
        completionHandler = completion
        #if canImport(CoreNFC)
        guard NFCTagReaderSession.readingAvailable else {
            completion(nil)
            return
        }
        let session = NFCTagReaderSession(pollingOption: [.iso14443, .iso15693, .iso18092], delegate: self, queue: nil)
        session?.alertMessage = alertMessage
        readerSession = session
        isScanning = true
        session?.begin()
        #else
        completion(nil)
        #endif
    }
}

#if canImport(CoreNFC)
extension NFCTagScannerService: NFCTagReaderSessionDelegate {
    nonisolated func tagReaderSessionDidBecomeActive(_ session: NFCTagReaderSession) {}

    nonisolated func tagReaderSession(_ session: NFCTagReaderSession, didInvalidateWithError error: Error) {
        Task { @MainActor in
            self.isScanning = false
            self.readerSession = nil
            let cb = self.completionHandler
            self.completionHandler = nil
            cb?(nil)
        }
    }

    nonisolated func tagReaderSession(_ session: NFCTagReaderSession, didDetect tags: [NFCTag]) {
        guard let firstTag = tags.first else { return }
        session.connect(to: firstTag) { error in
            if error != nil {
                session.invalidate()
                return
            }
            let uidBytes: Data
            switch firstTag {
            case .miFare(let tag):
                uidBytes = tag.identifier
            case .iso7816(let tag):
                uidBytes = tag.identifier
            case .iso15693(let tag):
                uidBytes = tag.identifier
            case .feliCa(let tag):
                uidBytes = tag.currentIDm
            @unknown default:
                uidBytes = Data()
            }

            let hexUID = "NFC-" + uidBytes.map { String(format: "%02X", $0) }.joined()
            session.invalidate()
            Task { @MainActor in
                self.isScanning = false
                self.readerSession = nil
                let cb = self.completionHandler
                self.completionHandler = nil
                cb?(hexUID)
            }
        }
    }
}
#endif
