run "defaults" {
  command = plan

  assert {
    condition     = output.values.ip == "192.168.0.1" && length(output.values.ips) == 3
    error_message = "Valid defaults must work without overrides."
  }
}

run "bad_ip" {
  command = plan
  variables {
    ip = "1920.1680.0.1"
  }
  expect_failures = [var.ip]
}

run "bad_ip_list" {
  command = plan
  variables {
    ips = ["192.168.0.1", "1.1.1.1", "1270.0.0.1"]
  }
  expect_failures = [var.ips]
}

run "uppercase" {
  command = plan
  variables {
    text = "Привет"
  }
  expect_failures = [var.text]
}

run "connor_only" {
  command = plan
  variables {
    in_the_end_there_can_be_only_one = { Dunkan = false, Connor = true }
  }
}

run "both_true" {
  command = plan
  variables {
    in_the_end_there_can_be_only_one = { Dunkan = true, Connor = true }
  }
  expect_failures = [var.in_the_end_there_can_be_only_one]
}

run "both_false" {
  command = plan
  variables {
    in_the_end_there_can_be_only_one = { Dunkan = false, Connor = false }
  }
  expect_failures = [var.in_the_end_there_can_be_only_one]
}

run "missing_flag" {
  command = plan
  variables {
    in_the_end_there_can_be_only_one = { Dunkan = true }
  }
  expect_failures = [var.in_the_end_there_can_be_only_one]
}
