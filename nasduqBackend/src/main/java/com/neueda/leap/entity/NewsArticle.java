package com.neueda.leap.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import lombok.Setter;

import java.time.Instant;
import java.util.UUID;

@Entity
@Getter
@Table(name = "news_articles")
public class NewsArticle {
    @Id
    @GeneratedValue(strategy = GenerationType.UUID)
    private UUID newsId;

    @Setter
    @Column(nullable = false)
    private String headline;

    @Setter
    @Column(nullable = false)
    private String source;

    @Setter
    @Column(nullable = false)
    private Instant publishedAt;

    @Setter
    private String url;
}
