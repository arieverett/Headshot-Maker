//
//  FaceCropper.swift
//  HeadShotCapture
//
//  Created by Ari Everett on 3/25/26.
//

import Foundation
import UIKit
import Vision
import CoreImage
import CoreImage.CIFilterBuiltins
import SwiftUI

struct FaceCropper {
    func detectAndCropFace(in image: UIImage) async -> UIImage? {
        guard let cgImage = image.cgImage else { return nil }

        let request = VNDetectHumanRectanglesRequest()
        request.upperBodyOnly = true

        do {
            let handler = VNImageRequestHandler(cgImage: cgImage)
            try handler.perform([request])

            guard let observation = request.results?.first else { return nil }

            let imageWidth = CGFloat(cgImage.width)
            let imageHeight = CGFloat(cgImage.height)
            let boundingBox = observation.boundingBox

            let x = boundingBox.origin.x * imageWidth
            let y = (1 - boundingBox.origin.y - boundingBox.height) * imageHeight
            let width = boundingBox.width * imageWidth
            let height = boundingBox.height * imageHeight

            let padding: CGFloat = 0.2
            let padX = width * padding
            let padY = height * padding
            let cropRect = CGRect(
                x: max(x - padX, 0),
                y: max(y - padY, 0),
                width: min(width + padX * 2, imageWidth - max(x - padX, 0)),
                height: min(height + padY * 2, imageHeight - max(y - padY, 0))
            )

            guard let cropped = cgImage.cropping(to: cropRect) else { return nil }
            return UIImage(cgImage: cropped, scale: image.scale, orientation: image.imageOrientation)
        } catch {
            print(error)
            return nil
        }
    }
}

enum BackgroundChoice: String, CaseIterable, Identifiable {
    case white, black, red, green, blue

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .white: .white
        case .black: .black
        case .red: .red
        case .green: .green
        case .blue: .blue
        }
    }

    var uiColor: UIColor {
        switch self {
        case .white: .white
        case .black: .black
        case .red: .systemRed
        case .green: .systemGreen
        case .blue: .systemBlue
        }
    }
}

struct HeadshotProcessor {
    private let context = CIContext()

    func makeHeadshot(from image: UIImage, backgroundColor: UIColor) async -> UIImage? {
        guard let cgImage = image.cgImage else { return image }

        let request = VNGeneratePersonSegmentationRequest()
        request.qualityLevel = .accurate
        request.outputPixelFormat = kCVPixelFormatType_OneComponent8

        do {
            let handler = VNImageRequestHandler(cgImage: cgImage)
            try handler.perform([request])

            guard let maskBuffer = request.results?.first?.pixelBuffer else {
                return image
            }

            let inputImage = CIImage(cgImage: cgImage)
            let maskImage = CIImage(cvPixelBuffer: maskBuffer)
            let scaledMask = scaleMask(maskImage, to: inputImage.extent)
            let backgroundImage = CIImage(color: CIColor(color: backgroundColor)).cropped(to: inputImage.extent)

            let filter = CIFilter.blendWithMask()
            filter.inputImage = inputImage
            filter.backgroundImage = backgroundImage
            filter.maskImage = scaledMask

            guard let output = filter.outputImage,
                  let outputCGImage = context.createCGImage(output, from: output.extent) else {
                return image
            }

            return UIImage(cgImage: outputCGImage, scale: image.scale, orientation: image.imageOrientation)
        } catch {
            print(error)
            return image
        }
    }

    private func scaleMask(_ maskImage: CIImage, to rect: CGRect) -> CIImage {
        let maskExtent = maskImage.extent
        let scaleX = rect.width / maskExtent.width
        let scaleY = rect.height / maskExtent.height
        return maskImage.transformed(by: CGAffineTransform(scaleX: scaleX, y: scaleY))
    }
}
