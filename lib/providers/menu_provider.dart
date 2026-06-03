import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../Models/erp_login_api.dart';

class MenuProvider extends ChangeNotifier {
  Map<String, List<Map<String, dynamic>>> _menuData = {};

  Map<String, List<Map<String, dynamic>>> get menuData => _menuData;

  List<String> get moduleTitles => _menuData.keys.map((k) => k.trim()).toList();

  List<dynamic> get menuItems {
    return _menuData.keys.map((key) {
      return ModuleItem(key.trim());
    }).toList();
  }

  /// Update the entire menu structure
  void setMenu(dynamic rawMenu) {
    _menuData = {};
    if (rawMenu is Map) {
      rawMenu.forEach((key, value) {
        if (value is List) {
          _menuData[key.trim()] = List<Map<String, dynamic>>.from(value);
        }
      });
    } else if (rawMenu is List) {
      // If it's a list, treat each element as a module
      for (var item in rawMenu) {
        if (item is Map && item.containsKey('name')) {
          _menuData[item['name'].toString().trim()] = [];
        }
      }
    }
    notifyListeners();
    _saveToPrefs();
  }

  /// Get sub-menus for a specific module (e.g., "PURCHASE")
  List<Map<String, dynamic>> getSubMenus(String moduleName) {
    // API keys are often uppercase with spaces, e.g., "PURCHASE", "ACCOUNTING ", " E-COMMERCE"
    // We try to match with normalized keys
    final normalizedKey = _findMatchingKey(moduleName);
    return _menuData[normalizedKey] ?? [];
  }

  /// Check if a menu item name matches a key in the menu and has children (is a Folder)
  bool isFolder(String itemName) {
    return _findMatchingKey(itemName) != null;
  }

  /// Get the children of a specific folder
  List<Map<String, dynamic>> getFolderContents(String folderName) {
    final key = _findMatchingKey(folderName);
    return key != null ? (_menuData[key] ?? []) : [];
  }

  /// Check if a module should be visible in the main grid
  bool isModuleVisible(String moduleName) {
    return _findMatchingKey(moduleName) != null;
  }

  /// Check if a sub-menu or action should be visible within a module
  bool isSubMenuVisible(String moduleName, String subMenuName) {
    final parentKey = _findMatchingKey(moduleName);
    if (parentKey == null) return false;

    final subMenus = _menuData[parentKey];
    if (subMenus == null || subMenus.isEmpty) return false;

    final searchSub = subMenuName.trim().toUpperCase();
    for (final item in subMenus) {
      final name = item['name']?.toString().trim().toUpperCase() ?? '';
      if (name == searchSub) return true;

      // Also handle cases where UI label might be "Create PR" but API is "Purchase Request "
      // We can add some common aliases if needed, but strict matching is safer.
    }
    return false;
  }

  String? _findMatchingKey(String moduleName) {
    final search = moduleName.trim().toUpperCase();

    // Exact match or simple trim match
    for (final key in _menuData.keys) {
      if (key.trim().toUpperCase() == search) return key;
    }

    // Explicit Mapping for common differences
    final mapping = {
      'DEALER MGMT': 'DEALER MANAGEMENT',
      'ECOMMERCE': ' E-COMMERCE',
      'PURCHASE': 'PURCHASE', // redundant but safe
      'SALES': 'SALES',
      'ACCOUNTING': 'ACCOUNTING ',
      'SERVICE': 'ERP SERVICE',
      'ERP SERVICE': 'SERVICE',
    };

    if (mapping.containsKey(search)) {
      final targetKey = mapping[search]!;
      for (final key in _menuData.keys) {
        if (key.toUpperCase() == targetKey.toUpperCase()) return key;
      }
    }

    return null;
  }

  Future<void> _saveToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_menu_data', json.encode(_menuData));
  }

  Future<void> loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('user_menu_data');
    if (saved != null) {
      try {
        final Map<String, dynamic> decoded = json.decode(saved);
        setMenu(decoded);
      } catch (e) {
        debugPrint("Error loading menu from prefs: $e");
      }
    } else {
      await fetchMenuFromServer();
    }
  }

  /// Fetch menu from server using stored credentials
  Future<void> fetchMenuFromServer() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cid = prefs.getString('cid') ?? prefs.getString('cid_str') ?? '';
      final roleId = prefs.getString('role_id') ?? '1';
      final deviceId = prefs.getString('device_id') ?? '1';
      final lat = prefs.getString('lt') ?? '123';
      final lng = prefs.getString('ln') ?? '145';

      if (cid.isEmpty) {
        debugPrint("MenuProvider => Cannot fetch menu: CID is missing");
        return;
      }

      final response = await ErpLoginApi.fetchMenu(
        cid: cid,
        roleId: roleId,
        deviceId: deviceId,
        lat: lat,
        lng: lng,
      );

      if (response['success'] == true && response['menu'] != null) {
        setMenu(response['menu']);
        debugPrint("MenuProvider => Successfully refreshed menu from server");
      } else {
        debugPrint(
            "MenuProvider => Failed to fetch menu: ${response['message']}");
      }
    } catch (e) {
      debugPrint("MenuProvider => Error fetching menu: $e");

      // FALLBACK to the user provided JSON if fetch fails
      _useProvidedFallback();
    }
  }

  void _useProvidedFallback() {
    final Map<String, dynamic> fallback = {
      "ERP SERVICE": [
        {
          "id": 31837,
          "name": "STORE SUPPORT"
        },
        {
          "id": 31595,
          "name": "Employee Complaint Raise"
        },
        {
          "id": 31840,
          "name": "DEPOT"
        },
        {
          "id": 31842,
          "name": "OTHERS"
        },
        {
          "id": 31846,
          "name": "RATE & REVIEW"
        },
        {
          "id": 31851,
          "name": "IN-OFFICE SERVICE"
        },
        {
          "id": 31862,
          "name": "SERVICE INVOICE"
        },
        {
          "id": 31866,
          "name": "SERVICE DETAILS"
        },
        {
          "id": 31869,
          "name": "SERVICE TICKETS"
        },
        {
          "id": 31875,
          "name": "SPARE DISPATCH"
        },
        {
          "id": 31881,
          "name": "ENGINEER SPARE ENTRY "
        },
        {
          "id": 31887,
          "name": "STANDBY MANAGE & TRACK"
        },
        {
          "id": 31893,
          "name": "AFTER SALES SUPPORT"
        },
        {
          "id": 31896,
          "name": "STORES"
        },
        {
          "id": 31897,
          "name": "EVOLUTION REPORT"
        },
        {
          "id": 31898,
          "name": "Mobile menu"
        },
        {
          "id": 3714,
          "name": "SERVICE TICKETS",
          "sub_menu": [
            {
              "id": 31870,
              "name": "Closed Tickets"
            },
            {
              "id": 31871,
              "name": "In Progress"
            },
            {
              "id": 31872,
              "name": "Assigned Tickets"
            },
            {
              "id": 31873,
              "name": "Verified Tickets"
            },
            {
              "id": 31874,
              "name": "All Tickets"
            }
          ]
        },
        {
          "id": 3721,
          "name": "SERVICE DETAILS",
          "sub_menu": [
            {
              "id": 31867,
              "name": "Service History"
            },
            {
              "id": 31868,
              "name": "Dashboard"
            }
          ]
        },
        {
          "id": 3724,
          "name": "SERVICE INVOICE",
          "sub_menu": [
            {
              "id": 31863,
              "name": "Warranty Invoices"
            },
            {
              "id": 31864,
              "name": "Invoice List"
            },
            {
              "id": 31865,
              "name": "Create Invoice"
            }
          ]
        },
        {
          "id": 3728,
          "name": "TOOLKIT MANAGEMENT",
          "sub_menu": [
            {
              "id": 31857,
              "name": "Damage / Lost Tools"
            },
            {
              "id": 31858,
              "name": "Toolkit verification"
            },
            {
              "id": 31859,
              "name": "Return Toolkit"
            },
            {
              "id": 31860,
              "name": "Assign Toolkit"
            },
            {
              "id": 31861,
              "name": "Toolkit List"
            }
          ]
        },
        {
          "id": 3734,
          "name": "STANDBY MANAGE & TRACK",
          "sub_menu": [
            {
              "id": 31888,
              "name": "Pending Returns"
            },
            {
              "id": 31889,
              "name": "Standby In Use"
            },
            {
              "id": 31890,
              "name": "Assign Standby Device"
            },
            {
              "id": 31891,
              "name": "Standby Stock"
            },
            {
              "id": 31892,
              "name": "Standby History"
            }
          ]
        },
        {
          "id": 3740,
          "name": "IN-OFFICE SERVICE",
          "sub_menu": [
            {
              "id": 31852,
              "name": "Service History"
            },
            {
              "id": 31853,
              "name": "Pending Pickup"
            },
            {
              "id": 31854,
              "name": "Ready for Delivery"
            },
            {
              "id": 31855,
              "name": "Service Assign"
            },
            {
              "id": 31856,
              "name": "Inward Products"
            }
          ]
        },
        {
          "id": 3746,
          "name": "RATE & REVIEW",
          "sub_menu": [
            {
              "id": 31847,
              "name": "Engineer Ratings"
            },
            {
              "id": 31848,
              "name": "Customer Reviews"
            },
            {
              "id": 31849,
              "name": "Feedback Analysis"
            },
            {
              "id": 31850,
              "name": "Low Ratings (Complaints)"
            }
          ]
        },
        {
          "id": 3752,
          "name": "ENGINEER SPARE ENTRY ",
          "sub_menu": [
            {
              "id": 31882,
              "name": "Spare Entry"
            },
            {
              "id": 31883,
              "name": "Spare Usage History"
            },
            {
              "id": 31884,
              "name": "Pending Spare Submission"
            },
            {
              "id": 31885,
              "name": "Spare Return Entry"
            },
            {
              "id": 31886,
              "name": "Spare Usage Entry"
            }
          ]
        },
        {
          "id": 3753,
          "name": "SPARE DISPATCH",
          "sub_menu": [
            {
              "id": 31876,
              "name": "All Shipments"
            },
            {
              "id": 31877,
              "name": "Delivered Spares"
            },
            {
              "id": 31878,
              "name": "In Transit"
            },
            {
              "id": 31879,
              "name": "Dispatch verification"
            },
            {
              "id": 31880,
              "name": "Dispatch History"
            }
          ]
        },
        {
          "id": 3772,
          "name": "OTHERS",
          "sub_menu": [
            {
              "id": 31843,
              "name": "Issue Category"
            },
            {
              "id": 31844,
              "name": "ISSUE CATEGORY"
            },
            {
              "id": 31845,
              "name": "TOOLS"
            }
          ]
        },
        {
          "id": 3779,
          "name": "AFTER SALES SUPPORT",
          "sub_menu": [
            {
              "id": 31894,
              "name": "All Queries"
            },
            {
              "id": 31895,
              "name": "Dashboard"
            }
          ]
        },
        {
          "id": 3784,
          "name": "DEPOT",
          "sub_menu": [
            {
              "id": 31841,
              "name": "Depot Entry"
            }
          ]
        },
        {
          "id": 3799,
          "name": "STORE SUPPORT",
          "sub_menu": [
            {
              "id": 31838,
              "name": "All Requirement"
            },
            {
              "id": 31839,
              "name": "Dashboard"
            }
          ]
        }
      ],
      "HRM": [
        {"id": 4607, "name": "Employee Life Cycle"},
        {
          "id": 2542,
          "name": "Employee Life Cycle",
          "sub_menu": [
            {"id": 4608, "name": "Resignation Process"},
            {"id": 4609, "name": "Transfer Management"},
            {"id": 4610, "name": "Confirmation Process"},
            {"id": 4611, "name": "Employee Details"},
            {"id": 4612, "name": "Memo&Termination"},
            {"id": 4613, "name": "SOP"}
          ]
        }
      ],
      "CRM": [
        {"id": 4588, "name": "Dashboard"},
        {"id": 4589, "name": "Lead/Enquiry"}
      ],
      "PURCHASE": [
        {"id": 4576, "name": "Dashboard"},
        {"id": 4577, "name": "Purchase Order (PO)"}
      ],
      "SALES": [
        {"id": 4573, "name": "Sales Dashboard"},
        {"id": 4568, "name": "Sales Invoice"}
      ],
      "MANUFACTURING": [
        {"id": 5001, "name": "Dashboard"},
        {"id": 5002, "name": "BOM"},
        {"id": 5003, "name": "Job Order"},
        {"id": 5004, "name": "Job Card"},
        {"id": 5005, "name": "Material Intent"},
        {"id": 5006, "name": "Productions"},
        {"id": 5007, "name": "Quality"}
      ]
    };
    setMenu(fallback);
  }
}

class ModuleItem {
  final String title;
  ModuleItem(this.title);
}
