package com.neueda.leap.dtos;

import com.neueda.leap.entity.NewsArticle;

import java.time.Instant;
import java.util.UUID;

public record NewsResponse(UUID newsId, String headline, String source, Instant publishedAt, String url) {
    public static NewsResponse from(NewsArticle article) {
        return new NewsResponse(article.getNewsId(), article.getHeadline(), article.getSource(),
                article.getPublishedAt(), article.getUrl());
    }
}
