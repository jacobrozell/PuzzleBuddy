//
//  PuzzlePhotoHero.swift
//  Puzzle Buddy
//

import SwiftUI

/// Edge-to-edge photo at the top of the detail screen. Swipe for more photos.
struct PuzzlePhotoHero: View {
    let photos: [PuzzlePhoto]
    let puzzleName: String

    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var visiblePhotoID: UUID?

    private var visiblePhotos: [PuzzlePhoto] {
        PuzzlePhotoSemantics.photosInOrder(photos).filter { $0.image != nil }
    }

    private var height: CGFloat {
        verticalSizeClass == .compact ? 200 : 280
    }

    var body: some View {
        let photos = visiblePhotos
        if photos.isEmpty {
            placeholder
        } else {
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    ForEach(Array(photos.enumerated()), id: \.element.id) { index, photo in
                        page(photo, label: label(index: index, count: photos.count))
                            .containerRelativeFrame(.horizontal)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollPosition(id: $visiblePhotoID)
            .scrollIndicators(.hidden)
            .scrollDisabled(photos.count == 1)
            .frame(height: height)
            .overlay(alignment: .bottom) {
                if photos.count > 1 {
                    pageDots(photos)
                }
            }
        }
    }

    /// Fills the frame when that trims only a little. Otherwise shows the whole photo over a blurred copy.
    @ViewBuilder
    private func page(_ photo: PuzzlePhoto, label: String) -> some View {
        if let image = photo.image {
            Color.clear
                .overlay {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .blur(radius: 24)
                        .opacity(0.6)
                        .accessibilityHidden(true)
                }
                .clipped()
                .overlay {
                    GeometryReader { geometry in
                        Image(uiImage: image)
                            .resizable()
                            .aspectRatio(contentMode: nearlyFills(image, in: geometry.size) ? .fill : .fit)
                            .frame(width: geometry.size.width, height: geometry.size.height)
                            .accessibilityLabel(label)
                    }
                }
                .clipped()
        }
    }

    private func nearlyFills(_ image: UIImage, in size: CGSize) -> Bool {
        guard image.size.width > 0, image.size.height > 0, size.width > 0, size.height > 0 else { return false }
        let ratio = (image.size.width / image.size.height) / (size.width / size.height)
        return min(ratio, 1 / ratio) > 0.85
    }

    private func label(index: Int, count: Int) -> String {
        guard count > 1 else { return "Puzzle photo for \(puzzleName)" }
        return "Photo \(index + 1) of \(count) for \(puzzleName)\(index == 0 ? ", cover" : "")"
    }

    private func pageDots(_ photos: [PuzzlePhoto]) -> some View {
        let current = visiblePhotoID ?? photos.first?.id
        return HStack(spacing: 6) {
            ForEach(photos) { photo in
                Circle()
                    .fill(.white.opacity(photo.id == current ? 1 : 0.45))
                    .frame(width: 7, height: 7)
            }
        }
        .padding(.horizontal, DS.Spacing.s2)
        .padding(.vertical, 6)
        .background(.black.opacity(0.4), in: Capsule())
        .padding(.bottom, DS.Spacing.s2)
        .accessibilityHidden(true)
    }

    private var placeholder: some View {
        VStack(spacing: DS.Spacing.s2) {
            Image(systemName: "puzzlepiece.extension.fill")
                .font(.system(size: 44))
                .foregroundStyle(Brand.accent)
            Text("No photo yet")
                .font(.subheadline)
                .foregroundStyle(Brand.textPrimary)
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 150)
        .background { BrandWash.mesh }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("No puzzle photo")
    }
}
