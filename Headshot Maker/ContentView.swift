//
//  ContentView.swift
//  HeadShotCapture
//
//  Created by Ari Everett on 3/18/26.
//

import SwiftUI

struct ContentView: View {
    @State private var sourcePhoto: UIImage?
    @State private var processedPhoto: UIImage?
    @State private var selectedBackground: BackgroundChoice = .white
    @State private var isProcessing = false
    
    private let processor = HeadshotProcessor()
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if let imageToShow = processedPhoto ?? sourcePhoto {
                        Image(uiImage: imageToShow)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .overlay(
                                RoundedRectangle(cornerRadius: 20)
                                    .stroke(.white, lineWidth: 3)
                            )
                            .shadow(radius: 10)
                    } else {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(.gray.opacity(0.15))
                            .frame(height: 420)
                            .overlay {
                                VStack(spacing: 12) {
                                    Image(systemName: "person.crop.square")
                                        .font(.system(size: 48))
                                    Text("Capture a photo to create your headshot")
                                        .font(.headline)
                                }
                                .foregroundStyle(.secondary)
                            }
                    }
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Background Color")
                            .font(.title2)
                        
                        HStack(spacing: 16) {
                            ForEach(BackgroundChoice.allCases) { choice in
                                Button {
                                    selectedBackground = choice
                                    Task {
                                        await updateProcessedPhoto()
                                    }
                                } label: {
                                    ZStack {
                                        Circle()
                                            .fill(choice.color)
                                            .frame(width: 42, height: 42)
                                        
                                        if selectedBackground == choice {
                                            Circle()
                                                .stroke(.primary, lineWidth: 3)
                                                .frame(width: 50, height: 50)
                                        }
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        
                        if isProcessing {
                            ProgressView("Updating background...")
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Headshot Maker")
            .onChange(of: sourcePhoto) { _, _ in
                Task {
                    await updateProcessedPhoto()
                }
            }
            .toolbar {
                ToolbarItemGroup(placement: .bottomBar) {
                    Spacer()
                    
                    NavigationLink {
                        CaptureView(photo: $sourcePhoto)
                    } label: {
                        Image(systemName: "camera.circle.fill")
                            .font(.system(size: 56))
                            .symbolRenderingMode(.palette)
                            .foregroundStyle(.white, .blue)
                    }
                    
                    Spacer()
                    
                    Menu {
                        Button("Save to Photo Library", systemImage: "photo") {
                            guard let image = processedPhoto ?? sourcePhoto else { return }
                            let imageSaver = ImageSaver()
                            imageSaver.writeToPhotoAlbum(image: image)
                        }
                        
                        Button("Save JPEG to Documents", systemImage: "square.and.arrow.down") {
                            guard let image = processedPhoto ?? sourcePhoto else { return }
                            exportJpegToDocuments(image: image, filename: "headshot-maker.jpg", quality: 0.95)
                        }
                    } label: {
                        Label("Save", systemImage: "square.and.arrow.down")
                    }
                }
            }
        }
    }
    
    private func updateProcessedPhoto() async {
        guard let sourcePhoto else {
            processedPhoto = nil
            return
        }
        
        isProcessing = true
        let color = selectedBackground.uiColor
        processedPhoto = await processor.makeHeadshot(from: sourcePhoto, backgroundColor: color)
        isProcessing = false
    }
}
