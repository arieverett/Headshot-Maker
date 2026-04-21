//
//  CaptureView.swift
//  Headshot Maker
//
//  Created by Ari Everett on 3/18/26.
//

import SwiftUI
import AVFoundation

struct CaptureView: View {
    @Environment(CaptureHandler.self) private var capture
    @Environment(\.dismiss) private var dismiss
    
    @Binding var photo: UIImage?
    
    private var sortedDevices: [AVCaptureDevice] {
        capture.devices.sorted { a, b in
            if a.position != b.position {
                return a.position == .front
            }
            
            let order: [AVCaptureDevice.DeviceType] = [
                .builtInWideAngleCamera,
                .builtInUltraWideCamera,
                .builtInTelephotoCamera
            ]
            
            return (order.firstIndex(of: a.deviceType) ?? 99) <
                (order.firstIndex(of: b.deviceType) ?? 99)
        }
    }
    
    var body: some View {
        ZStack {
            CameraPreviewView(session: capture.session)
                .ignoresSafeArea()
        }
        .onAppear {
            capture.start()
            
            if let frontDevice = sortedDevices.first(where: { $0.position == .front }) {
                capture.changeCameraInput(device: frontDevice)
            }
        }
        .onDisappear {
            capture.stop()
        }
        .toolbar {
            ToolbarItemGroup(placement: .bottomBar) {
                Spacer()
                
                Button {
                    Task {
                        await capturePhoto()
                    }
                } label: {
                    Image(systemName: "camera.circle.fill")
                        .font(.largeTitle)
                        .foregroundStyle(.white)
                }
                
                Spacer()
                
                Menu {
                    ForEach(sortedDevices, id: \.uniqueID) { device in
                        Button {
                            capture.changeCameraInput(device: device)
                        } label: {
                            if capture.isCurrentInput(device: device) {
                                Label(cameraDisplayName(for: device), systemImage: "camera.fill")
                            } else {
                                Label(cameraDisplayName(for: device), systemImage: "camera")
                            }
                        }
                    }
                } label: {
                    Label("Camera Menu", systemImage: "arrow.triangle.2.circlepath.camera")
                }
            }
        }
    }
    
    private func capturePhoto() async {
        guard let capturedPhoto = await capture.capturePhoto() else {
            return
        }
        
        self.photo = capturedPhoto
        dismiss()
    }
    
    private func cameraDisplayName(for device: AVCaptureDevice) -> String {
        switch (device.position, device.deviceType) {
        case (.front, .builtInWideAngleCamera):
            return "Front Camera"
        case (.front, .builtInUltraWideCamera):
            return "Front Camera - Wide"
        case (.back, .builtInWideAngleCamera):
            return "Back Camera"
        case (.back, .builtInUltraWideCamera):
            return "Back Camera - Wide"
        case (.back, .builtInTelephotoCamera):
            return "Back Camera - Zoom 2x"
        default:
            return device.localizedName
        }
    }
}
