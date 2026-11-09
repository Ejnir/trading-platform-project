package com.neueda.leap.repo;

import com.neueda.leap.entity.Company;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.UUID;
import java.util.List;

public interface CampaniesRepo extends JpaRepository<Company, UUID> {
    List<Company> findByCompanyId(UUID companyId);
    
}
