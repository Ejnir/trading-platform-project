package com.neueda.leap.rest;

import com.neueda.leap.DTOs.NewsArticle;
import com.neueda.leap.service.NewsService;
import lombok.AllArgsConstructor;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

@RestController
@RequestMapping("/markets/news")
@AllArgsConstructor
public class NewsController {
    private final NewsService newsService;

    @GetMapping
    public List<NewsArticle> getMarketNews() {
        return newsService.getMarketNews();
    }

    @GetMapping("/{symbol}")
    public List<NewsArticle> getCompanyNews(@PathVariable String symbol) {
        return newsService.getCompanyNews(symbol);
    }
}
