//
//  ContentView.swift
//  Headshot Maker
//
//  Created by Ari Everett on 3/18/26.
//

import SwiftUI

struct ContentView: View {
    @State private var sourcePhoto: UIImage?
    @State private var processedPhoto: UIImage?
    @State private var selectedBackground: BackgroundChoice = .original
    @State private var isProcessing = false
    @State private var showingCaptureView = false
    
    private let processor = HeadshotProcessor()
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    if let imageToShow = processedPhoto ?? sourcePhoto {
                        ZStack(alignment: .topLeading) {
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
                            
                            Button {
                                sourcePhoto = nil
                                processedPhoto = nil
                                selectedBackground = .original
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.title)
                                    .foregroundStyle(.white)
                                    .padding(10)
                                    .background(.black.opacity(0.55))
                                    .clipShape(Circle())
                            }
                            .padding(8)
                        }
                    } else {
                        RoundedRectangle(cornerRadius: 20)
                            .fill(.gray.opacity(0.12))
                            .frame(height: 420)
                            .overlay {
                                VStack(spacing: 14) {
                                    Image(systemName: "person.crop.square")
                                        .font(.system(size: 48))
                                    
                                    Text("Capture a photo to create your headshot")
                                        .font(.headline)
                                        .multilineTextAlignment(.center)
                                    
                                    VStack(alignment: .leading, spacing: 8) {
                                        Text("1. Just one person in the photo, selfie or someone else")
                                        Text("2. Have the subject stand in a place with good lighting and good contrast or distance from the background")
                                        HStack(spacing: 4) {
                                            Text("3. Tap the")
                                            Image(systemName: "camera.fill")
                                            Text("icon below to begin")
                                        }
                                    }
                                    .font(.subheadline)
                                    .multilineTextAlignment(.leading)
                                }
                                .foregroundStyle(.secondary)
                                .padding(.horizontal, 24)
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
                                    if choice == .original {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 10)
                                                .fill(.white)
                                                .frame(width: 54, height: 42)
                                                .overlay(
                                                    RoundedRectangle(cornerRadius: 10)
                                                        .stroke(.black, lineWidth: 1.5)
                                                )
                                            
                                            Text("Clear")
                                                .font(.caption2)
                                                .foregroundStyle(.black)
                                        }
                                        .overlay {
                                            if selectedBackground == choice {
                                                RoundedRectangle(cornerRadius: 12)
                                                    .stroke(.primary, lineWidth: 3)
                                                    .frame(width: 60, height: 48)
                                            }
                                        }
                                    } else {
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
            .background(Color(red: 0.97, green: 0.96, blue: 0.94))
            .navigationTitle("Headshot Maker")
            .onChange(of: sourcePhoto) { _, _ in
                Task {
                    await updateProcessedPhoto()
                }
            }
            .sheet(isPresented: $showingCaptureView) {
                CaptureView(photo: $sourcePhoto)
            }
            .toolbar {
                ToolbarItemGroup(placement: .bottomBar) {
                    Spacer()
                    
                    Button {
                        showingCaptureView = true
                    } label: {
                        Image(systemName: "camera.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(.white)
                            .frame(width: 64, height: 64)
                            .background(Circle().fill(.black))
                    }
                    .buttonStyle(.plain)
                    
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
        
        if selectedBackground == .original {
            processedPhoto = sourcePhoto
            return
        }
        
        isProcessing = true
        let color = selectedBackground.uiColor
        processedPhoto = await processor.makeHeadshot(from: sourcePhoto, backgroundColor: color)
        isProcessing = false
    }
}

enum BackgroundChoice: String, CaseIterable, Identifiable {
    case original
    case white
    case black
    case red
    case green
    case blue
    
    var id: String { rawValue }
    
    var color: Color {
        switch self {
        case .original: return .clear
        case .white: return .white
        case .black: return .black
        case .red: return .red
        case .green: return .green
        case .blue: return .blue
        }
    }
    
    var uiColor: UIColor {
        switch self {
        case .original: return .clear
        case .white: return .white
        case .black: return .black
        case .red: return .red
        case .green: return .systemGreen
        case .blue: return .systemBlue
        }
    }
}
