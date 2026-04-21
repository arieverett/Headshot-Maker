//
//  TextRecognizer.swift
//  HeadShotCapture
//
//  Created by Ari Everett on 4/1/26.
//

import Foundation
import Observation

@Observable
class TextRecognizer {
    var allTranscripts: [RecipeLine] = []
    var summary: String = ""
}

struct RecipeLine: Identifiable, Equatable {
    var id = UUID()
    var text: String
}
