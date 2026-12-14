package com.neueda.leap.entity;

import jakarta.persistence.DiscriminatorValue;
import jakarta.persistence.Entity;

@Entity
@DiscriminatorValue("ANALYST")
public class Analyst extends Account {
}
