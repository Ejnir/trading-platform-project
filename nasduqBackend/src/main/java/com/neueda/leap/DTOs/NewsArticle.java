package com.neueda.leap.DTOs;

public record NewsArticle(
        long id,
        String headline,
        String summary,
        String source,
        String url,
        String imageUrl,
        long publishedAt) {
}
