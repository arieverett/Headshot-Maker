//
//  HeadshotProcessor.swift
//  Headshot Maker
//
//  Created by Ari Everett on 4/21/26.
//

import Foundation
import UIKit
import Vision
import CoreImage
import CoreImage.CIFilterBuiltins

struct HeadshotProcessor {
    func makeHeadshot(from image: UIImage, backgroundColor: UIColor) async -> UIImage? {
        let croppedImage = await FaceCropper().detectAndCropFace(in: image) ?? image
        guard let croppedCGImage = croppedImage.cgImage else { return croppedImage }

        do {
            let request = GeneratePersonSegmentationRequest()
            request.qualityLevel = .accurate

            let maskObservation = try await request.perform(on: croppedCGImage)

            let ciContext = CIContext()

            let inputCI = CIImage(cgImage: croppedCGImage)
            let rawMaskCGImage = try maskObservation.cgImage
            let rawMaskCI = CIImage(cgImage: rawMaskCGImage)

            let scaleX = inputCI.extent.width / rawMaskCI.extent.width
            let scaleY = inputCI.extent.height / rawMaskCI.extent.height

            let maskCI = rawMaskCI.transformed(
                by: CGAffineTransform(scaleX: scaleX, y: scaleY)
            )

            let backgroundCI = CIImage(color: CIColor(color: backgroundColor))
                .cropped(to: inputCI.extent)

            let blendFilter = CIFilter.blendWithMask()
            blendFilter.inputImage = inputCI
            blendFilter.backgroundImage = backgroundCI
            blendFilter.maskImage = maskCI

            guard let outputImage = blendFilter.outputImage,
                  let outputCGImage = ciContext.createCGImage(outputImage, from: outputImage.extent) else {
                return croppedImage
            }

            return UIImage(
                cgImage: outputCGImage,
                scale: croppedImage.scale,
                orientation: croppedImage.imageOrientation
            )
        } catch {
            print("HeadshotProcessor error: \(error)")
            return croppedImage
        }
    }
}
