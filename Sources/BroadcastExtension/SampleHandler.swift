import ReplayKit
import VideoToolbox

class SampleHandler: RPBroadcastSampleHandler {
    override func broadcastStarted(withSetupInfo setupInfo: [String : NSObject]?) {
        print("KirKingDom: Bắt đầu luồng truyền màn hình qua USB...")
    }
    
    override func processSampleBuffer(_ sampleBuffer: CMSampleBuffer, with sampleBufferType: RPSampleBufferType) {
        switch sampleBufferType {
        case .video:
            break
        default:
            break
        }
    }
}
