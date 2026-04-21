//
//  CaptureHandler.swift
//  Headshot Maker
//
//  Created by Ari Everett on 3/18/26.
//

import Foundation
import SwiftUI
import AVFoundation

@Observable
class CaptureHandler: NSObject {
    let session = AVCaptureSession()
    private let photoOutput = AVCapturePhotoOutput()
    private var photoContinuation: CheckedContinuation<UIImage?, Never>? = nil
    
    var isSessionRunning = false
    var cameraAccessDenied = false
    var devices: [AVCaptureDevice] = []
    private var currentCaptureDevice: AVCaptureDevice?
    private let savedDeviceKey = "CurrentCaptureDevice"
    
    //speed things up?
    private var hasConfiguredSession = false
    
    func setup() async {
        if hasConfiguredSession { return }

        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            print("Capture authorized")
        case .notDetermined:
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            guard granted else {
                cameraAccessDenied = true
                return
            }
        default:
            cameraAccessDenied = true
            return
        }

        configureSession()
        devices = discoverCaptureDevices()
        hasConfiguredSession = true
    }
    
    func start() {
        Task.detached { [session] in
            if !session.isRunning {
                session.startRunning()
            }
            await MainActor.run {
                self.isSessionRunning = true
            }
        }
    }

    func stop() {
        Task.detached { [session] in
            if session.isRunning {
                session.stopRunning()
            }
            await MainActor.run {
                self.isSessionRunning = false
            }
        }
    }
    
    func capturePhoto() async -> UIImage? {
        await withCheckedContinuation { continuation in
            photoContinuation = continuation
            let settings = AVCapturePhotoSettings()
            photoOutput.capturePhoto(with: settings, delegate: self)
        }
    }
    
    private func configureSession() {
        session.beginConfiguration()
        session.sessionPreset = .photo
        
        defer {
            session.commitConfiguration()
        }
        
        guard let device = getCaptureDevice() else { return }
        guard makeCurrentCaptureDevice(device: device) else { return }
        
        guard session.canAddOutput(photoOutput) else {
            print("Warning, session can't add photoOutput")
            return
        }
        session.addOutput(photoOutput)
    }
    
    private func discoverCaptureDevices() -> [AVCaptureDevice] {
        let candidates: [(AVCaptureDevice.DeviceType, AVCaptureDevice.Position)] = [
            (.builtInWideAngleCamera, .front),
            (.builtInUltraWideCamera, .front),
            (.builtInWideAngleCamera, .back),
            (.builtInUltraWideCamera, .back),
            (.builtInTelephotoCamera, .back)
        ]
        
        var discovered: [AVCaptureDevice] = []
        
        for (type, position) in candidates {
            if let device = AVCaptureDevice.default(type, for: .video, position: position) {
                if !discovered.contains(where: { $0.uniqueID == device.uniqueID }) {
                    discovered.append(device)
                }
            }
        }
        
        return discovered
    }
    
    func cameraDisplayName(for device: AVCaptureDevice) -> String {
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
            return "Back Camera - Zoom"
        default:
            return device.localizedName
        }
    }
    
    func changeCameraInput(device: AVCaptureDevice) {
        if let captureInput = session.inputs.first {
            session.removeInput(captureInput)
        }
        
        guard makeCurrentCaptureDevice(device: device) else { return }
        session.commitConfiguration()
    }
    
    func makeCurrentCaptureDevice(device: AVCaptureDevice) -> Bool {
        guard let input = try? AVCaptureDeviceInput(device: device) else {
            print("Warning, AVCaptureDeviceInput failed.")
            return false
        }
        
        guard session.canAddInput(input) else {
            return false
        }
        
        session.addInput(input)
        currentCaptureDevice = device
        saveAsCurrent(device: device)
        return true
    }
    
    func saveAsCurrent(device: AVCaptureDevice) {
        if let encodedData = try? JSONEncoder().encode(device.uniqueID) {
            UserDefaults.standard.set(encodedData, forKey: savedDeviceKey)
        }
    }
    
    func deviceFromSavedDefault() -> AVCaptureDevice? {
        if let savedData = UserDefaults.standard.data(forKey: savedDeviceKey) {
            if let decodedUniqueID = try? JSONDecoder().decode(String.self, from: savedData) {
                return AVCaptureDevice(uniqueID: decodedUniqueID)
            }
        }
        return nil
    }
    
    func getCaptureDevice() -> AVCaptureDevice? {
        if let device = deviceFromSavedDefault() {
            return device
        }
        
        if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) {
            return device
        }
        
        return nil
    }
    
    func isCurrentInput(device: AVCaptureDevice) -> Bool {
        return device.uniqueID == currentCaptureDevice?.uniqueID
    }
}

extension CaptureHandler: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        if let error {
            print(error)
            photoContinuation?.resume(returning: nil)
            photoContinuation = nil
            return
        }
        
        guard let data = photo.fileDataRepresentation(),
              let image = UIImage(data: data) else {
            photoContinuation?.resume(returning: nil)
            photoContinuation = nil
            return
        }
        
        let finalImage: UIImage
        if currentCaptureDevice?.position == .front {
            finalImage = mirrorImageHorizontally(image)
        } else {
            finalImage = image
        }
        
        photoContinuation?.resume(returning: finalImage)
        photoContinuation = nil
    }
    
    private func mirrorImageHorizontally(_ image: UIImage) -> UIImage {
        let renderer = UIGraphicsImageRenderer(size: image.size)
        return renderer.image { context in
            let cgContext = context.cgContext
            
            cgContext.translateBy(x: image.size.width, y: 0)
            cgContext.scaleBy(x: -1, y: 1)
            
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }
}
