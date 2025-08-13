public class CR_emailSendFromtemplate {
    
     public static string generateEmailBody(Map<String,Object> inpMap, String emailBody){
        system.debug('inpMap'+inpMap);
         system.debug('emailBody'+emailBody);
        for(string strfld : emailBody.split('params_')){
            string fldName = strfld.split('[^a-zA-Z0-9_]')[0];
            System.Debug('..............................................'+fldName);
            if(!emailBody.startsWith(fldName.trim())){
                 if(inpMap.containsKey(fldName.trim())){
                   emailbody= emailBody.replace('params_'+fldName.trim(),(String) inpMap.get(fldName.trim()));
                } 
        	}
        }
        return emailBody;
    }

}