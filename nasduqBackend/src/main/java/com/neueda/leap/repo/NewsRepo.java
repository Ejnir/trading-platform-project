package com.neueda.leap.repo;

import com.neueda.leap.entity.NewsArticle;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface NewsRepo extends JpaRepository<NewsArticle, UUID> {
    List<NewsArticle> findAllByOrderByPublishedAtDesc(Pageable pageable);
}
