mock_provider "opentelekomcloud" {
  mock_data "opentelekomcloud_cce_addon_templates_v3" {
    defaults = {
      addons = [{
        addon_version   = "1.0.0"
        cluster_ip      = ""
        euleros_version = ""
        image_version   = ""
        obs_url         = ""
        platform        = ""
        swr_addr        = ""
        swr_user        = ""
      }]
    }
  }
}

mock_provider "random" {}
mock_provider "tls" {}

variables {
  name                            = "test"
  cluster_vpc_id                  = "00000000-0000-0000-0000-000000000001"
  cluster_subnet_id               = "00000000-0000-0000-0000-000000000002"
  cluster_public_access           = false
  node_storage_encryption_enabled = false
  node_availability_zones         = ["eu-de-01", "eu-de-02", "eu-de-03"]
  node_count                      = 1
  node_flavor                     = "s3.xlarge.4"
  autoscaler_node_max             = 35
}

run "default_maximum" {
  command = plan

  assert {
    condition     = alltrue([for pool in opentelekomcloud_cce_node_pool_v3.cluster_node_pool : pool.max_node_count == 35])
    error_message = "All zones must use autoscaler_node_max by default."
  }
}

run "zone_maximums" {
  command = plan
  variables {
    autoscaler_node_max_by_zone = { eu-de-01 = 35, eu-de-02 = 19, eu-de-03 = 12 }
  }

  assert {
    condition = (
      opentelekomcloud_cce_node_pool_v3.cluster_node_pool["eu-de-01"].max_node_count == 35 &&
      opentelekomcloud_cce_node_pool_v3.cluster_node_pool["eu-de-02"].max_node_count == 19 &&
      opentelekomcloud_cce_node_pool_v3.cluster_node_pool["eu-de-03"].max_node_count == 12
    )
    error_message = "Each zone must use its configured maximum."
  }
}

run "partial_overrides" {
  command = plan
  variables {
    autoscaler_node_max_by_zone = { eu-de-02 = 19 }
  }

  assert {
    condition = (
      opentelekomcloud_cce_node_pool_v3.cluster_node_pool["eu-de-01"].max_node_count == 35 &&
      opentelekomcloud_cce_node_pool_v3.cluster_node_pool["eu-de-02"].max_node_count == 19 &&
      opentelekomcloud_cce_node_pool_v3.cluster_node_pool["eu-de-03"].max_node_count == 35
    )
    error_message = "Zones without an override must use autoscaler_node_max."
  }
}

run "unknown_zone" {
  command = plan
  variables {
    autoscaler_node_max_by_zone = { eu-de-04 = 12 }
  }
  expect_failures = [opentelekomcloud_cce_cluster_v3.cluster]
}

run "maximum_below_minimum" {
  command = plan
  variables {
    autoscaler_node_min         = 3
    autoscaler_node_max_by_zone = { eu-de-01 = 2 }
  }
  expect_failures = [opentelekomcloud_cce_cluster_v3.cluster]
}

run "fractional_maximum" {
  command = plan
  variables {
    autoscaler_node_max_by_zone = { eu-de-01 = 1.5 }
  }
  expect_failures = [var.autoscaler_node_max_by_zone]
}
