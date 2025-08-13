public class CR_calculateCaseAge {

    public static void calculateCaseAge(List<Case> newCases) {
        try {
            String defaultBusinessHourName = Configuration__mdt.getInstance('BusinessHours').Value__c;
            Integer workingHour = Integer.valueOf(Configuration__mdt.getInstance('WorkingHour').Value__c);

            Set<Id> ownerIds = new Set<Id>();
            for (Case c : newCases) {
                if (c.OwnerId != null) {
                    ownerIds.add(c.OwnerId);
                }
            }

            Map<Id, String> userRoleMap = new Map<Id, String>();
            for (User u : [SELECT Id, User_Role__c FROM User WHERE Id IN :ownerIds]) {
                userRoleMap.put(u.Id, String.isBlank(u.User_Role__c) ? defaultBusinessHourName : u.User_Role__c);
            }

            Set<String> roleNames = new Set<String>(userRoleMap.values());
            Map<String, Id> roleBHMap = new Map<String, Id>();
            for (BusinessHours bh : [SELECT Id, Name FROM BusinessHours WHERE Name IN :roleNames]) {
                roleBHMap.put(bh.Name, bh.Id);
            }

            List<Case> casesToUpdate = new List<Case>();
            Map<Id, Integer> parentChildAgingMap = new Map<Id, Integer>();

            for (Case c : newCases) {
                String roleName = userRoleMap.get(c.OwnerId);
                Id bhId = roleBHMap.get(roleName);

                if (bhId == null) continue;

                Map<String, Object> agingData = calculateAging(c, bhId);
                Integer days = Integer.valueOf(agingData.get('days'));

                if (c.RecordType != null && c.RecordType.Name == 'External Specialist' && c.ParentId != null) {
                    if (!parentChildAgingMap.containsKey(c.ParentId) || parentChildAgingMap.get(c.ParentId) < days) {
                        parentChildAgingMap.put(c.ParentId, days);
                        c.CR_Aging_In_Days__c = days;
                        casesToUpdate.add(c);
                    }
                    continue;
                }

                c.Aging__c = String.valueOf(agingData.get('agingString'));
                c.CR_Aging_In_Days__c = days;
                c.Aging_In_Minute__c = calculateTotalMinutes(days,
                                                              Integer.valueOf(agingData.get('hours')),
                                                              Integer.valueOf(agingData.get('mins')));
                c.CR_Resolution_Type__c = (days > 1) ? 'Non FTR' : c.CR_Resolution_Type__c;
                c.CR_Aging_In_Days_TAT__c = getPicklistValue(days);
                casesToUpdate.add(c);
            }

            if (!casesToUpdate.isEmpty()) {
                update casesToUpdate;
            }

            if (!parentChildAgingMap.isEmpty()) {
                List<Case> parentUpdates = new List<Case>();
                for (Id parentId : parentChildAgingMap.keySet()) {
                    parentUpdates.add(new Case(
                        Id = parentId,
                        CR_Child_Aging_In_Days__c = parentChildAgingMap.get(parentId)
                    ));
                }
                update parentUpdates;
            }

        } catch (Exception e) {
            CR_HandleCustomException.LogException(e, null);
        }
    }

    public static Map<String, Object> calculateAging(Case c, Id businessHoursId) {
        Integer workingHour = Integer.valueOf(Configuration__mdt.getInstance('WorkingHour').Value__c);
        DateTime endTime = (c.ClosedDate != null) ? c.ClosedDate : System.now();

        Long diffMilliseconds = BusinessHours.diff(businessHoursId, c.CreatedDate, endTime);
        Decimal totalDiff = Decimal.valueOf(diffMilliseconds) / (1000 * 60 * 60 * workingHour);

        Integer days = Integer.valueOf(totalDiff);
        Decimal hours = (totalDiff - days) * workingHour;
        Decimal mins = (hours - Integer.valueOf(hours)) * 60;

        String agingString = days + ' Days ' + Integer.ValueOf(hours) + ' Hours ' + Integer.ValueOf(mins) + ' Minutes';

        return new Map<String, Object>{
            'days' => days,
            'hours' => hours,
            'mins' => mins,
            'agingString' => agingString
        };
    }

    private static Integer calculateTotalMinutes(Integer days, Integer hours, Integer minutes) {
        Integer workingHour = Integer.valueOf(Configuration__mdt.getInstance('WorkingHour').Value__c);
        Integer daysInMinutes = days * workingHour * 60;
        Integer hoursInMinutes = hours * 60;
        return daysInMinutes + hoursInMinutes + minutes;
    }

    public static String getPicklistValue(Integer value) {
        if (value >= 0 && value <= 3) {
            return '0-3';
        } else if (value >= 4 && value <= 5) {
            return '4-5';
        } else if (value >= 6 && value <= 10) {
            return '6-10';
        } else if (value >= 11 && value <= 15) {
            return '11-15';
        } else if (value > 15) {
            return '15 above';
        } else {
            return 'Invalid';
        }
    }
}