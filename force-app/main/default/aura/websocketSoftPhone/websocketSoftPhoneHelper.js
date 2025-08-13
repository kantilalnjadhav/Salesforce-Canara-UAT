({

    initializeSIP : function(component, helper) {
        console.log('<-- Initializing SIP -->');
        
        
        let softphoneDialer = component.find("softphoneDialer");
        if (softphoneDialer) {
            softphoneDialer.updateConnectionStatus('Connecting...');
        }
        
        let userDetails = component.get("v.userSettings");
        
        let socket = new JsSIP.WebSocketInterface('wss://webrtc.kfintech.com:8089/ws');
        let configuration = {
            sockets: [socket],
            uri: `sip:${userDetails.ctiPort}@webrtc.kfintech.com`,
                password: userDetails.ctiUserPassword 
    };
    
    let userAgent = new JsSIP.UA(configuration);
    component.set("v.userAgent", userAgent);
    
    console.log("user Agent",userAgent);
    
    let connectionTimeout = setTimeout(() => {
    if (component.get("v.connectionStatus") === "Connecting...") {
    component.set("v.connectionStatus", "Not Connected");
    component.set("v.isConnected", false);
    component.set("v.isUserAvailable", false);
}
 }, 10000);

 // Start connection health check
    //helper.startConnectionHealthCheck(component, helper);

userAgent.on('connected', (result) => {
    
    console.log("SIP User connected",result);
    let softphoneDialer= component.find("softphoneDialer");
    // Only now set the final Connected status
    if (softphoneDialer) {
    softphoneDialer.updateConnectionStatus('Connected');
}
    
});
            userAgent.on('registered', (result) => {
            console.log("SIP User registered successfully",result);
            clearTimeout(connectionTimeout);
            let softphoneDialer= component.find("softphoneDialer");
            // Only now set the final Connected status
            if (softphoneDialer) {
            softphoneDialer.updateConnectionStatus('Connected');
        }
            
            //component.set("v.connectionStatus", "Connected");
            component.set("v.isConnected", true);
            component.set("v.isUserAvailable", true);
    		//component.set("v.reconnectAttempts", 0); // Reset reconnect attempts on successful registration
      		
    		 //Set sipConnectedSince if not already set and start refresh timer
        //if (!component.get("v.sipConnectedSince")) {
          //  component.set("v.sipConnectedSince", Date.now());
        //}
        //helper.startSipRefreshTimer(component, helper);
    
        });
            
            userAgent.on('registrationFailed', (error) => {
            console.log("SIP Registration failed", error);
            clearTimeout(connectionTimeout);
            let softphoneDialer= component.find("softphoneDialer");
            if (softphoneDialer) {
            softphoneDialer.updateConnectionStatus('Not Connected');
        }
            //component.set("v.connectionStatus", "Not Connected");
            component.set("v.isConnected", false);
            component.set("v.isUserAvailable", false);
        });

            userAgent.on('disconnected', (result) => {
            console.log("SIP User disconnected", result);
            // Only update status if we're not in a break
            if (!component.get("v.showBreakTimer") && 
            !component.get("v.showMorningBreakTimer") && 
            !component.get("v.showEveningBreakTimer")) {
            let softphoneDialer= component.find("softphoneDialer");
            if (softphoneDialer) {
            softphoneDialer.updateConnectionStatus('Not Connected');
        }
            //component.set("v.connectionStatus", "Not Connected");
            component.set("v.isConnected", false);
        }
        });


    userAgent.on('newRTCSession', function (data) {
    let session = data.session;
    
    
    // Set initial mute state
    component.set("v.isMuted", false);
    component.set("v.isHold", false);
    
    session.on('muted', function() {
    console.log("Call muted");
    component.set("v.isMuted", true);
});
    
    session.on('unmuted', function() {
    console.log("Call unmuted");
    component.set("v.isMuted", false);
});
    session.on('hold', function() {
    console.log("Call held");
    component.set("v.isHold", true);
});
    session.on('unhold', function() {
    console.log("Call resumed");
    component.set("v.isHold", false);
    
    // Reinitialize the audio stream after unhold
    let stream = session.connection.getRemoteStreams()[0];
    let remoteAudio = document.getElementById('remoteAudio');
    if (stream && remoteAudio) {
    remoteAudio.srcObject = null;
    remoteAudio.srcObject = stream;
    remoteAudio.play().catch(function(error) {
    console.log("Audio play failed:", error);
});
}
});

    
    
    session.on('accepted', function () {
    console.log("Call accepted");
    console.log("outbound call accepted");
    //helper.startUpdatingTalkEndTime(component, session);
    
    component.set("v.showSipRefresh", false);
    
    const currentTime = new Date().toISOString();
    const ringStartTime = component.get("v.ringStartTime");
    //const ringStartTime = new Date(session.start_time).toISOString();
    
    helper.handleAddagentCallLog(component,session,'Accepted',currentTime);  
   
    //helper.handleCallStatusUpdate(component,session,'Accepted',ringStartTime,currentTime,currentTime);
    
    window.onbeforeunload = function(e) {
    e.preventDefault();
    e.returnValue = 'Call is in progress. Are you sure you want to leave?';
    return e.returnValue;
    //return 'Call is in progress. Are you sure you want to leave?';
    
};
    
    
    if(component.get("v.isIncomingCall")) {
     helper.openCallCenterCaseRecordTab(component, session);
    component.set("v.callAnswered", true);
    component.set("v.playCallTune", false);
    component.set("v.callStatus", "In Call with: " + component.get("v.incomingCallerIdentity"));
}
    
    
    component.set("v.callStatus", "In Outgoing Call");
    component.set('v.startRing', false);	
    let stream = session.connection.getRemoteStreams()[0];
    let remoteAudio=document.getElementById('remoteAudio');
    remoteAudio.srcObject = stream;
    
    // Get the LWC component and call handleCallAccepted
    
    let softphoneCallScreen = component.find("softphoneCallScreen");
    console.log("softphoneCallScreen Name"+softphoneCallScreen);
    if (softphoneCallScreen) {
    
    softphoneCallScreen.handleCallAccepted();
    console.log("Call Accepted for starttimer");
}
    /* if (session.direction === 'incoming') {
                // NEW: Check if we can accept calls
                if (!component.get("v.canAcceptCalls")) {
                    console.log('Cannot accept calls during wrap-up');
                    session.terminate();
                    return;
                }
        }*/
    
    helper.showUserToast(
    "Call Accepted", 
    "You are now in a call", 
    "success"
    );
    
    // console.log("2Remote Identity Data --> " + JSON.stringify(session.remote_identity));
    // console.log("2custom Data --> " + JSON.stringify(session.data));
    // console.log("2direction Data --> " + session.direction);
    // console.log("2local_identity Data --> " + JSON.stringify(session.local_identity));
    // console.log("2start_time Data --> " + session.start_time);
    // console.log("2end_time Data --> " + session.end_time);
});
   
    session.on('ended', function () {
    			console.log("Outbound call ended");
            //Remove beforeunload
           //window.onbeforeunload = null;
               // helper.resetComponentState(component);
            helper.stopUpdatingTalkEndTime(component);
            // Final update of Talk End Time
    //helper.updateCallEndTimeFinal(component, session);
            
      //helper.handleCallStatusUpdate(component,session,'Disconnected',null,null,null);
			const currentTime = new Date().toISOString();
           helper.handleAddagentCallLog(component,session,'Disconnected',currentTime);  
			            
                if(component.get('v.isIncomingCall')) {
                    let callerNumber = session.remote_identity._uri._user;
                    
                    console.log('cr call number --> ' + callerNumber);
                    
            
                    let action = component.get("c.updateCRCallLog");
                    action.setParams({
                        callNumber: callerNumber
                    });

                    
                    console.log('work done 1');
                    action.setCallback(this, function(response) {
                        console.log('work done');
                        
                        let state = response.getState();
                        if (state === "SUCCESS") {
                            let callLogId = response.getReturnValue();
                            console.log("CR_Call_Log__c updated successfully. Call Log ID:", callLogId);

                            if (callLogId) {
                                component.set("v.callLogId", callLogId);
                                console.log('call log id -> ' + component.get("v.callLogId"));
                                
                                // Publish the Call Log ID using LMS
                                // let messageChannel = component.find("messageChannel");
                                // messageChannel.publish({
                                //     callLogId: callLogId
                                // });
                            }
                        } else {
                            console.error("Failed to update CR_Call_Log__c: ", response.getError());
                        }
                    });

                    $A.enqueueAction(action);

                    
                    
                    console.log('cr call number done --> ' + callerNumber);
                }
                
                 // Maintain wrap-up/break state after call ends
        const isInWrapUp = component.get("v.isInWrapUp");
        const showBreakTimer = component.get("v.showBreakTimer");
		const showMorningBreakTimer = component.get("v.showMorningBreakTimer");
		const showEveningBreakTimer = component.get("v.showEveningBreakTimer");

		

        if (isInWrapUp) {
            component.set("v.isInWrapUp", true);
            component.set("v.showDialer", false);
        }
        else if (showBreakTimer) {
            component.set("v.showBreakTimer", true);
            component.set("v.showDialer", false);
       }
            else if(showMorningBreakTimer){
                component.set("v.showMorningBreakTimer", true);
                component.set("v.showDialer", false);
            }
                else if(showEveningBreakTimer){
                    
                    component.set("v.showEveningBreakTimer", true);
                    component.set("v.showDialer", false);
                }
            

                //component.set("v.isInWrapUp", true);
	component.set("v.isInWrapUp", true);
       component.set("v.callStatus", "");
    component.set('v.startRing', false);
    component.set('v.isOutgoingCall', false);
    //component.set("v.showDialer", true);
    //component.set("v.showDialer", false);
    component.set('v.session', null);
    component.set('v.isIncomingCall', false);
    component.set('v.playCallTune', false);
    component.set("v.callAnswered", false);
    component.set("v.ringStartTime", null);
	   helper.showUserToast(
                    "Call Ended", 
                    "Your call is ended", 
                    "success"
                );
                // console.log("1Remote Identity Data --> " + JSON.stringify(session.remote_identity));
                // console.log("1custom Data --> " + JSON.stringify(session.data));
                // console.log("1direction Data --> " + session.direction);
                // console.log("1local_identity Data --> " + JSON.stringify(session.local_identity));
                // console.log("1start_time Data --> " + session.start_time);
                // console.log("1end_time Data --> " + session.end_time);

            });
 	session.on('progress', function () {
            console.log("Call progress...........");
                      
        });

    session.on('cancel', function () {
            console.log("Call Cancel...........");
                      
        });
	session.on('terminated', function () {
            console.log("Call terminated...........");
                      
        });
	session.on('rejected', function () {
            console.log("Call rejected...........");
                      
        });

  	session.on('failed', function (error) {
                console.log("Call failed");
                //remove beforeunload
                // window.onbeforeunload = null;
                helper.stopUpdatingTalkEndTime(component);
                
                 // Preserve wrap-up state if active
   				 const isInWrapUp = component.get("v.isInWrapUp");
                const showBreakTimer = component.get("v.showBreakTimer");
                const showMorningBreakTimer = component.get("v.showMorningBreakTimer");
		const showEveningBreakTimer = component.get("v.showEveningBreakTimer");
                
             
                // Keep dialer hidden during wrap-up/break
        component.set("v.showDialer", false);
        if (isInWrapUp) {
            component.set("v.isInWrapUp", true);
        }
        else if (showBreakTimer) {
            component.set("v.showBreakTimer", true);
        }
            else if(showMorningBreakTimer){
                component.set("v.showMorningBreakTimer", true);
            }
                else if(showEveningBreakTimer){
                    component.set("v.showEveningBreakTimer", true);
                }
                
                if(component.get("v.isIncomingCall")) {
                    const currentTime = new Date().toISOString();
                    const ringStartTime = component.get("v.ringStartTime");
                    //const ringStartTime = new Date(session.start_time).toISOString();
                    helper.handleAddagentCallLog(component,session,'Missed',currentTime);  
                    //helper.handleCallStatusUpdate(component,session,'Missed',ringStartTime,currentTime,null);
                }
                if(component.get("v.isOutgoingCall")) {
                    const currentTime = new Date().toISOString();
                    const ringStartTime = component.get("v.ringStartTime");
                    //const ringStartTime = new Date(session.start_time).toISOString();
                    
                    helper.handleAddagentCallLog(component,session,'Disconnected',currentTime);  
                    //helper.handleCallStatusUpdate(component,session,'Disconnected',ringStartTime,currentTime,null);
                }
                 helper.resetComponentState(component);
                
                // Reset other states
        component.set('v.isIncomingCall', false);
        component.set('v.playCallTune', false);
        component.set("v.session", null);
        component.set('v.isOutgoingCall', false);
        component.set('v.startRing', false);
        component.set("v.callAnswered", false);
        component.set("v.ringStartTime", null);
     
                
                //component.set('v.isIncomingCall', false);
                //component.set('v.playCallTune', false);
               // component.set("v.showDialer", true);
               // component.set("v.session", null);
               // component.set('v.isOutgoingCall', false);
               // component.set('v.startRing', false);
                 //component.set("v.callAnswered", false);
        //component.set("v.ringStartTime", null);
               /* helper.showUserToast(
                    "Call failed", 
                    "Your call is failed", 
                    "error"
                );*/
                // console.log("3Remote Identity Data --> " + JSON.stringify(session.remote_identity));
                // console.log("3custom Data --> " + JSON.stringify(session.data));
                // console.log("3direction Data --> " + session.direction);
                // console.log("3local_identity Data --> " + JSON.stringify(session.local_identity));
                // console.log("3start_time Data --> " + session.start_time);
                // console.log("3end_time Data --> " + session.end_time);
            });

	if(!component.get("v.isIncomingCall") && !component.get("v.isOutgoingCall") && session.direction === 'incoming') {
        helper.openUtilityTab(component);    	 
		const isInWrapUp = component.get("v.isInWrapUp");
                 const showBreakTimer = component.get("v.showBreakTimer");
                const showMorningBreakTimer = component.get("v.showMorningBreakTimer");
                const showEveningBreakTimer = component.get("v.showEveningBreakTimer");
                
              // Combined check for wrap-up and break
    if (isInWrapUp || showBreakTimer || showMorningBreakTimer || showEveningBreakTimer) {
        // Keep dialer hidden and maintain current screen
        component.set("v.showDialer", false);
        
        if (isInWrapUp) {
            component.set("v.isInWrapUp", true);
        } else if (showBreakTimer) {
            component.set("v.showBreakTimer", true);
        }
            else if(showMorningBreakTimer){
                component.set("v.showMorningBreakTimer",true);
            }
                else if(showEveningBreakTimer){
                    component.set("v.showEveningBreakTimer",true);
			}
        
        console.log("Rejecting incoming call - Agent unavailable");
        //component.set("v.connectionStatus", "Connected");
        //component.set("v.isConnected", true);
        
         // Reject the call
        session.terminate({
            status_code: 486,  // Busy Here
            reason_phrase: isInWrapUp ? "Agent in wrap-up" : "Agent on break"
        });
        
    
        
        return;
    }
            
			
            
            console.log("Incoming Call");
            const ringStartTime = new Date().toISOString();
            console.log("Ring Start Time captured:", ringStartTime);
            component.set("v.ringStartTime", ringStartTime);
            
                // Update LWC component state to prevent status changes during ringing
               /* let softphoneDialer = component.find("softphoneDialer");
                if (softphoneDialer) {
                    softphoneDialer.setCallState({
                        isRinging: true
                    });
                }*/
            
            let callerNumber = session.remote_identity._uri._user;
            
        component.set("v.showSipRefresh", false);
          
            
            //component.set("v.isConnected", true);
            component.set("v.connectionStatus", "Connected");	
            component.set("v.isConnected", true);
            component.set("v.isUserAvailable", true);
            
            component.set("v.isIncomingCall", true);
            component.set("v.playCallTune", true);
            component.set("v.showDialer", false);
            component.set('v.session', session);
            
            // Initial call log with proper timestamp
            //helper.handleCallStatusUpdate(component,session,'Ringing',ringStartTime, null,null);
            
            helper.handleAddagentCallLog(component,session,'Ringing',ringStartTime);  
            helper.fetchCallerTypeandLanguage(component, callerNumber);
            
            let incomingNumber =session.remote_identity._display_name;
            //let formattedNumber = incomingNumber.substring(2, 12);
            let formattedNumber = incomingNumber.slice(-10); // Extracts last 10 characters
            
            console.log("Original incoming number:" + incomingNumber);
            console.log("formatted incomingnumber" + formattedNumber);
            
            component.set('v.incomingCallerIdentity', formattedNumber);           
            console.log("Remote Identity Data --> " + JSON.stringify(session.remote_identity));
            console.log("Remote Identity Data --> " + JSON.stringify(session.remote_identity));
            console.log("custom Data --> " + JSON.stringify(session.data));
            console.log("direction Data --> " + session.direction);
            console.log("local_identity Data --> " + JSON.stringify(session.local_identity));
            console.log("start_time Data --> " + session.start_time);
            console.log("end_time Data --> " + session.end_time);
            
            
            helper.searchNumber(component, formattedNumber);
    		
			//helper.openInvestorSearchTab(component, session);
            //helper.openCallCenterCaseRecordTab(component, session);
                //component.set('v.incomingCallerIdentity', session.remote_identity._display_name);
                //helper.searchNumber(component, session.remote_identity._display_name);
            helper.openUtilityTab(component);
                /*helper.showUserToast(
                    "Incoming call", 
                    "Your have an incoming call from : " + session.remote_identity._display_name, 
                    "info"
                );*/
            }
        });

        userAgent.start();
    },

    initializeMedia: function (component, extension) {
        navigator.mediaDevices.getUserMedia({
            audio: true,
            video: false
            }).then(function (stream) {  
                var localAudio = document.getElementById('localAudio');
                localAudio.srcObject = stream;
            }).catch(function (e) {
                console.error(`${e.name}: ${e.message}`);
            }); 
    },

    adjustPanelSize: function (component) {

        var sldsUtilitypanel = document.querySelector(".slds-utility-panel__body");
        if (sldsUtilitypanel) {
            sldsUtilitypanel.style.height = '100%';
        }
    },

    renderPanel: function (cmp, params) {
        if (params.type) {
            $A.createComponent(params.type, params.attributes, function (newPanel) {
                if (cmp.isValid()) {
                    cmp.set('v.body', [newPanel]);
                }
            });
        }
    },


    makeClickToDialCall: function (component, helper, phoneNumber) {
        let isOutgoingCall = component.get('v.isOutgoingCall');
        if(isOutgoingCall) {
            helper.showUserToast("Outgoing call", "You are already in a call.", "warning");
        } else {
            let input = component.get("v.inputNumber");
            if (input != null){
            let inputNumber = phoneNumber;
            component.set("v.inputNumber", inputNumber);
            }
            console.log('Number ---> ' + inputNumber);
            if(inputNumber === null || inputNumber === '' || inputNumber === undefined) {

                helper.showUserToast("Empty Number", "Phone Number is not valid", "error");

            } else {

                component.set('v.isOutgoingCall', true);
                component.set("v.showDialer", false);
                helper.initializeMedia(component);
                component.set('v.startRing', true);

                let userAgent = component.get("v.userAgent");

                const targetURI = JsSIP.URI.parse(`sip:38${inputNumber}@webrtc.kfintech.com`);//388756198390 8840214664 6397102133 9821953709
                const options = {
                    mediaConstraints: { audio: true },
                };
                let session = userAgent.call(targetURI, options);
                component.set('v.session', session);
                console.log('<-- Make call session Session click to dial -->');
                component.set("v.callStatus", "Making Click to call to -> " + inputNumber);
            }
        }
        
    },

    showUserToast: function(title, message, type) {
        var toastEvent = $A.get("e.force:showToast");
        if (toastEvent) {
            toastEvent.setParams({
                "title": title, 
                "message": message,
                "type": type,
                "mode": "dismissible"
            });
            toastEvent.fire();
        }
    },
            
           

    searchNumber: function (component,  phoneNumber) {
        // const phoneNumber = component.get("v.phoneNumber");
        if (!phoneNumber) {
            alert("Please enter a phone number.");
            return;
        }

        const action = component.get("c.searchPhoneNumber");
        action.setParams({ phoneNumber: phoneNumber });

        action.setCallback(this, function (response) {
            const state = response.getState();
            if (state === "SUCCESS") {
                console.log('Phone number ---> ' + response.getReturnValue());
                setTimeout(() => {
                    component.set("v.displayName", response.getReturnValue());
                }, 1000);
                // component.set("v.displayName", response.getReturnValue());
            } else {
                console.error("Failed to fetch caller details: ", response.getError());
            }
        });

        $A.enqueueAction(action);
    }, 
    openUtilityTab: function(component) {
    try {
     
        var utilityAPI = component.find("utilitybar");
        if (utilityAPI) {
            utilityAPI.openUtility()
                .then(() => {
                    // Initial load minimization
                    if (component.get("v.isInitialLoad")) {
                        console.log('Initial load detected, will minimize in 5 seconds');
                        window.setTimeout(() => {
                            utilityAPI.minimizeUtility()
                                .then(() => {
                                    console.log('Utility bar minimized successfully');
                                    component.set("v.isInitialLoad", false);
                                })
                                .catch(error => {
                                    console.error('Failed to minimize utility bar:', error);
                                });
                        }, 5000);
                    } else {
                        // Check stored state for subsequent opens
                        let storedState = sessionStorage.getItem('softphoneState');
                        if (storedState) {
                            let state = JSON.parse(storedState);
                            // Only minimize if we're showing the default dialer
                            if (state.showDialer && 
                                !state.showBreakTimer && 
                                !state.showMorningBreakTimer && 
                                !state.showEveningBreakTimer) {
                                utilityAPI.minimizeUtility()
                                    .then(() => {
                                        console.log('Utility bar minimized based on stored state');
                                    })
                                    .catch(error => {
                                        console.error('Failed to minimize utility bar:', error);
                                    });
                            }
                        }
                    }
                })
                .catch(error => {
                    console.error('Failed to open utility bar:', error);
                });
        }
                                
                                
    } catch (error) {
        console.error('Error handling utility bar:', error);
    }
},		
                 
    updateUserSettings: function (component, event, helper) {
        const newSettings = component.get("v.newSettings");
        const action = component.get("c.updateUserCTISettings");
        action.setParams({ wrapper: newSettings });

        action.setCallback(this, function (response) {
            const state = response.getState();
            if (state === "SUCCESS") {
                alert("User settings updated successfully!");
            } else {
                console.error("Failed to update user settings: ", response.getError());
            }
        });
        $A.enqueueAction(action);
    },
                  
     handleAddagentCallLog: function(component, session,status, dateTime) {
         let callerNumber = session.remote_identity._uri._user;
         console.log(`Agent call status is ${status} for number: ${callerNumber}`);
         console.log(`Date Time: ${dateTime}`);
         let isIncoming = component.get("v.isIncomingCall");
         
         let action = component.get("c.createAgentStatusLog");
        action.setParams({
            callNumber: callerNumber,
            callStatus: status,
            dateTimeToUpdate: dateTime,
            isIncoming: isIncoming 
        });
        
        action.setCallback(this, function(response) {
            let state = response.getState();
            if (state === "SUCCESS") {
                console.log(`Agent Call log created to ${status} successfully`);
            } else {
                console.error(`Failed to create Agent Call log: `, response.getError());
            }
        });
        
        $A.enqueueAction(action);
     },
     handleCallStatusUpdate: function(component, session, status, ringStartTime, ringEndTime, talkStartTime) {
        let callerNumber = session.remote_identity._uri._user;
        console.log(`Updating call status to ${status} for number: ${callerNumber}`);
        console.log(`Ring Start: ${ringStartTime}, Ring End: ${ringEndTime}, Talk Start: ${talkStartTime}`);
        let isIncoming = component.get("v.isIncomingCall")
        let action = component.get("c.updateCallStatus");
        action.setParams({
            callNumber: callerNumber,
            callStatus: status,
            ringStartTime: ringStartTime,
            ringEndTime: ringEndTime,
            talkStartTime: talkStartTime,
            isIncoming: isIncoming
           
        });
        
        action.setCallback(this, function(response) {
            let state = response.getState();
            if (state === "SUCCESS") {
                console.log(`Call status updated to ${status} successfully`);
            } else {
                console.error(`Failed to update call status: `, response.getError());
            }
        });
        
        $A.enqueueAction(action);
    },
                  
     resetComponentState: function(component) {	
            let softphoneDialer = component.find("softphoneDialer");
         if (softphoneDialer) {
             // Preserve status before reset
             softphoneDialer.preserveCurrentStatus();
         }
    
         // Store current wrap-up state
         const isInWrapUp = component.get("v.isInWrapUp");
         const showBreakTimer = component.get("v.showBreakTimer");
         const showMorningBreakTimer = component.get("v.showMorningBreakTimer");
         const showEveningBreakTimer = component.get("v.showEveningBreakTimer");      
         
         component.set("v.isIncomingCall", false);
         component.set("v.playCallTune", false);
         //component.set("v.showDialer", true);
         //component.set("v.showDialer", false);
         //component.set("v.showDialer", isInWrapUp ? false : true); // Keep dialer hidden during wrap-up       
         //component.set("v.isInWrapUp", isInWrapUp); // Preserve wrap-up state
         //component.set("v.showDialer", showBreakTimer ? false : true);
         //component.set("v.isInWrapUp", true);
         component.set("v.session", null);
         component.set("v.callAnswered", false);
         component.set("v.isOutgoingCall", false);
         component.set("v.startRing", false);
         component.set("v.callStatus", "");
         component.set("v.incomingCallerIdentity", "");
             
         if (isInWrapUp) {
             component.set("v.showDialer", false);
             component.set("v.isInWrapUp", true);
         } else if (showBreakTimer) {
             component.set("v.showDialer", false);
             component.set("v.showBreakTimer", true);
         } else if(showMorningBreakTimer){
             component.set("v.showDialer", false);
             component.set("v.showMorningBreakTimer", true);
         }
             else if(showEveningBreakTimer){
                 component.set("v.showDialer", false);
                 component.set("v.showEveningBreakTimer", true);
             }
                 else {
                     component.set("v.showDialer", true);
                 }
         
         if (softphoneDialer) {
             // Restore status after reset
             softphoneDialer.restoreStatus();
         }

            
    },
                    
     startUpdatingTalkEndTime: function (component, session) {
         console.log("Starting Talk End Time updates every second");
         
         let updateInterval = setInterval(() => {
             const talkEndTime = new Date().toISOString();
             let callerNumber = session.remote_identity._uri._user;
             
             console.log('Updating talk end time very secind',talkEndTime);
             let action = component.get("c.updateCallEndTime");
             action.setParams({
             callNumber: callerNumber,
             talkEndTime: talkEndTime
         });
         
         action.setCallback(this, function (response) {
             let state = response.getState();
             if (state === "SUCCESS") {
                 console.log("Talk end time updated successfully:", talkEndTime);
             } else {
                 console.error("Failed to update talk end time:", response.getError());
             }
         });
         
         $A.enqueueAction(action);
     }, 1000); // Update every second
                                    
        component.set("v.updateInterval", updateInterval);
	},
	 stopUpdatingTalkEndTime: function (component) {
    let updateInterval = component.get("v.updateInterval");
    if (updateInterval) {
        clearInterval(updateInterval);
        console.log("Stopped Talk End Time updates.");
        component.set("v.updateInterval", null);
    }
},
   	 updateCallEndTimeFinal: function (component, session) {
    const talkEndTime = new Date().toISOString();
    let callerNumber = session.remote_identity._uri._user;

    let action = component.get("c.updateCallEndTime");
    action.setParams({
        callNumber: callerNumber,
        talkEndTime: talkEndTime,
        wasAnswered: component.get("v.callAnswered")
    });

    action.setCallback(this, function (response) {
        let state = response.getState();
        if (state === "SUCCESS") {
            console.log("Final Talk End Time updated successfully:", talkEndTime);
        } else {
            console.error("Failed to update final Talk End Time:", response.getError());
        }
    });

    $A.enqueueAction(action);
},
        
   /*  updateHoldTime: function(component, session, isHoldStart, holdStartTime, holdEndTime,holdCount) {
    let callerNumber = session.remote_identity._uri._user;
    console.log(`Updating hold times for number: ${callerNumber}`);
    console.log('Hold Start Time:', holdStartTime);
    console.log('Hold End Time:', holdEndTime);
    
    let action = component.get("c.updateHoldTime");
    action.setParams({
        callNumber: callerNumber,
        holdStartTime: holdStartTime,
        holdEndTime: holdEndTime,
        isHoldStart: isHoldStart,
        holdCount:holdCount
    });
    
    action.setCallback(this, function(response) {
        let state = response.getState();
        if (state === "SUCCESS") {
            if (isHoldStart) {
                console.log('Hold start time updated successfully:', holdStartTime);
            } else {
                console.log('Hold end time updated successfully:', holdEndTime);
            }
        } else {
            console.error('Failed to update hold time:', response.getError());
        }
    });
    
    $A.enqueueAction(action);
},*/
                                    
     updateComponentState: function(component, newState) {
        // Update component attributes
        Object.keys(newState).forEach(key => {
            component.set("v." + key, newState[key]);
        });

        // Save state to sessionStorage
        let fullState = {
            showDialer: component.get("v.showDialer"),
            showBreakTimer: component.get("v.showBreakTimer"),
            showMorningBreakTimer: component.get("v.showMorningBreakTimer"),
            showEveningBreakTimer: component.get("v.showEveningBreakTimer"),
            ShowBusy: component.get("v.ShowBusy"),
            isUserAvailable: component.get("v.isUserAvailable"),
            connectionStatus: component.get("v.connectionStatus"),
            
             // Add timestamp for sync
            timestamp: new Date().getTime(),
            
            // Add break start times
        breakStartTime: component.get("v.breakStartTime"),
        morningBreakStartTime: component.get("v.morningBreakStartTime"),
        eveningBreakStartTime: component.get("v.eveningBreakStartTime")
        };
        
        sessionStorage.setItem('softphoneState', JSON.stringify(fullState));
    },
     clearStoredState: function() {
    sessionStorage.removeItem('softphoneState');
},
     applyStoredState: function(component, state) {
        // Apply stored state to component
        component.set("v.showDialer", state.showDialer);
        component.set("v.showBreakTimer", state.showBreakTimer);
        component.set("v.showMorningBreakTimer", state.showMorningBreakTimer);
        component.set("v.showEveningBreakTimer", state.showEveningBreakTimer);
        component.set("v.ShowBusy", state.ShowBusy);
        component.set("v.isUserAvailable", state.isUserAvailable);
        component.set("v.connectionStatus", state.connectionStatus);
                 
          // Apply break start times if they exist
    if (state.breakStartTime) component.set("v.breakStartTime", state.breakStartTime);
    if (state.morningBreakStartTime) component.set("v.morningBreakStartTime", state.morningBreakStartTime);
    if (state.eveningBreakStartTime) component.set("v.eveningBreakStartTime", state.eveningBreakStartTime);
    },
      
     

// Add cleanup method
	cleanup: function(component) {
    const channel = component.get('v.messageChannel');
    if (channel) {
        channel.close();
    }
},               


	forceLunchBreakEnd: function(component) {
    try {
        console.log('Ending lunch break and checking connection status');
        
        // First check current SIP connection
        let userAgent = component.get("v.userAgent");
        let isConnected = userAgent && userAgent.isConnected();
        
        // Update break states
        component.set("v.showBreakTimer", false);
        component.set("v.showDialer", true);
        component.set("v.isUserAvailable", true);

        // Set connection status based on actual SIP state
        if (isConnected) {
            component.set("v.connectionStatus", "Connected");
            component.set("v.isConnected", true);
        } else {
            component.set("v.connectionStatus", "Connecting...");
            component.set("v.isConnected", false);
            
            // Only initialize SIP if actually disconnected
            this.initializeSIP(component, this);
        }

        // Update user settings
        let userSettings = component.get("v.userSettings");
        if (userSettings) {
            userSettings.ctiUserPreference = 'Available';
            component.set("v.userSettings", userSettings);
            
            let action = component.get("c.updateUserCTISettings");
            action.setParams({ wrapper: userSettings });
            
            action.setCallback(this, function(response) {
                if (response.getState() === "SUCCESS") {
                    // No need to reinitialize SIP here
                    console.log('User settings updated successfully');
                }
            });
            
            $A.enqueueAction(action);
        }
    } catch (error) {
        console.error('Error in forceLunchBreakEnd:', error);
        component.set("v.connectionStatus", "Not Connected");
        component.set("v.isConnected", false);
    }
},
         
  	forceMorningBreakEnd: function(component) {
    try {
        console.log('Ending lunch break and checking connection status');
        
        // First check current SIP connection
        let userAgent = component.get("v.userAgent");
        let isConnected = userAgent && userAgent.isConnected();
        
        // Update break states
        component.set("v.showBreakTimer", false);
        component.set("v.showDialer", true);
        component.set("v.isUserAvailable", true);

        // Set connection status based on actual SIP state
        if (isConnected) {
            component.set("v.connectionStatus", "Connected");
            component.set("v.isConnected", true);
        } else {
            component.set("v.connectionStatus", "Connecting...");
            component.set("v.isConnected", false);
            
            // Only initialize SIP if actually disconnected
            this.initializeSIP(component, this);
        }

        // Update user settings
        let userSettings = component.get("v.userSettings");
        if (userSettings) {
            userSettings.ctiUserPreference = 'Available';
            component.set("v.userSettings", userSettings);
            
            let action = component.get("c.updateUserCTISettings");
            action.setParams({ wrapper: userSettings });
            
            action.setCallback(this, function(response) {
                if (response.getState() === "SUCCESS") {
                    // No need to reinitialize SIP here
                    console.log('User settings updated successfully');
                }
            });
            
            $A.enqueueAction(action);
        }
    } catch (error) {
        console.error('Error in forceLunchBreakEnd:', error);
        component.set("v.connectionStatus", "Not Connected");
        component.set("v.isConnected", false);
    }
},

	forceEveningBreakEnd: function(component) {
    try {
        console.log('Ending lunch break and checking connection status');
        
        // First check current SIP connection
        let userAgent = component.get("v.userAgent");
        let isConnected = userAgent && userAgent.isConnected();
        
        // Update break states
        component.set("v.showBreakTimer", false);
        component.set("v.showDialer", true);
        component.set("v.isUserAvailable", true);

        // Set connection status based on actual SIP state
        if (isConnected) {
            component.set("v.connectionStatus", "Connected");
            component.set("v.isConnected", true);
        } else {
            component.set("v.connectionStatus", "Connecting...");
            component.set("v.isConnected", false);
            
            // Only initialize SIP if actually disconnected
            this.initializeSIP(component, this);
        }

        // Update user settings
        let userSettings = component.get("v.userSettings");
        if (userSettings) {
            userSettings.ctiUserPreference = 'Available';
            component.set("v.userSettings", userSettings);
            
            let action = component.get("c.updateUserCTISettings");
            action.setParams({ wrapper: userSettings });
            
            action.setCallback(this, function(response) {
                if (response.getState() === "SUCCESS") {
                    // No need to reinitialize SIP here
                    console.log('User settings updated successfully');
                }
            });
            
            $A.enqueueAction(action);
        }
    } catch (error) {
        console.error('Error in forceLunchBreakEnd:', error);
        component.set("v.connectionStatus", "Not Connected");
        component.set("v.isConnected", false);
    }
},
/*forceEveningBreakEnd: function(component) {
    component.set("v.showEveningBreakTimer", false);
    component.set("v.showDialer", true);
    this.resetBreakState(component);
    let userSettings = component.get("v.userSettings");
        if (userSettings) {
            userSettings.ctiUserPreference = 'Available';
            component.set("v.userSettings", userSettings);
            
            let action = component.get("c.updateUserCTISettings");
            action.setParams({ wrapper: userSettings });
            
            action.setCallback(this, function(response) {
                if (response.getState() === "SUCCESS") {
                   
                    
                     setTimeout(() => {
                        component.set("v.connectionStatus", "Connected");
                        component.set("v.isConnected", true);
                        
                        // Initialize SIP after showing Connecting
                        let userAgent = component.get("v.userAgent");
                        if (!userAgent || !userAgent.isConnected()) {
                            helper.initializeSIP(component, helper);
                        }
                    }, 2000);
                    
                    let userAgent = component.get("v.userAgent");
                    if (!userAgent || !userAgent.isConnected()) {
                        helper.initializeSIP(component, helper);
                    }
                }
            });
            
            $A.enqueueAction(action);
        }
},*/
forceBusyStatusEnd: function(component) {
    try {
        console.log('Ending lunch break and checking connection status');
        
        // First check current SIP connection
        let userAgent = component.get("v.userAgent");
        let isConnected = userAgent && userAgent.isConnected();
        
        // Update break states
        component.set("v.showBreakTimer", false);
        component.set("v.showDialer", true);
        component.set("v.isUserAvailable", true);

        // Set connection status based on actual SIP state
        if (isConnected) {
            component.set("v.connectionStatus", "Connected");
            component.set("v.isConnected", true);
        } else {
            component.set("v.connectionStatus", "Connecting...");
            component.set("v.isConnected", false);
            
            // Only initialize SIP if actually disconnected
            this.initializeSIP(component, this);
        }

        // Update user settings
        let userSettings = component.get("v.userSettings");
        if (userSettings) {
            userSettings.ctiUserPreference = 'Available';
            component.set("v.userSettings", userSettings);
            
            let action = component.get("c.updateUserCTISettings");
            action.setParams({ wrapper: userSettings });
            
            action.setCallback(this, function(response) {
                if (response.getState() === "SUCCESS") {
                    // No need to reinitialize SIP here
                    console.log('User settings updated successfully');
                }
            });
            
            $A.enqueueAction(action);
        }
    } catch (error) {
        console.error('Error in forceLunchBreakEnd:', error);
        component.set("v.connectionStatus", "Not Connected");
        component.set("v.isConnected", false);
    }
},
/*forceBusyStatusEnd: function(component) {
    component.set("v.ShowBusy", false);
    component.set("v.showDialer", true);
    this.resetBreakState(component);
     let userSettings = component.get("v.userSettings");
        if (userSettings) {
            userSettings.ctiUserPreference = 'Available';
            component.set("v.userSettings", userSettings);
            
            let action = component.get("c.updateUserCTISettings");
            action.setParams({ wrapper: userSettings });
            
            action.setCallback(this, function(response) {
                if (response.getState() === "SUCCESS") {
                  
                     setTimeout(() => {
                        component.set("v.connectionStatus", "Connected");
                        component.set("v.isConnected", true);
                        
                        // Initialize SIP after showing Connecting
                        let userAgent = component.get("v.userAgent");
                        if (!userAgent || !userAgent.isConnected()) {
                            helper.initializeSIP(component, helper);
                        }
                    }, 2000);
                    let userAgent = component.get("v.userAgent");
                    if (!userAgent || !userAgent.isConnected()) {
                        helper.initializeSIP(component, helper);
                    }
                }
            });
            
            $A.enqueueAction(action);
        }
},*/

resetBreakState: function(component) {
    component.set("v.connectionStatus", "Connecting...");
    component.set("v.isUserAvailable", true);
    component.set("v.isConnected", true);
    
    // Initialize SIP connection
    let userAgent = component.get("v.userAgent");
    if (!userAgent || !userAgent.isConnected()) {
        this.initializeSIP(component, this);
    }
},


       handleBreakEndEvent: function(component, eventData) {
    try {
        if (!eventData) return;
        
        const event = JSON.parse(eventData);
        const currentTime = new Date().getTime();
        const currentSessionId = window.sessionStorage.getItem('softphoneSessionId');

        // Process if event is recent (within 2 seconds) and from different tab
        if (event.timestamp && 
            (currentTime - event.timestamp) < 2000 && 
            event.sessionId !== currentSessionId) {
            
            // Force end break
            this.forceEndBreak(component);
            
            // Update component state
            this.updateComponentState(component, {
                showDialer: true,
                showBreakTimer: false,
                showMorningBreakTimer: false,
                showEveningBreakTimer: false,
                ShowBusy: false,
                isUserAvailable: true,
                connectionStatus: "Connecting..."
            });
             // Reinitialize SIP connection if needed
            setTimeout(() => {
                let userAgent = component.get("v.userAgent");
                if (!userAgent || !userAgent.isConnected()) {
                    this.initializeSIP(component, this);
                }
            }, 1000);
        }
    } catch (error) {
        console.error('Error handling break end event:', error);
    }
},
        
        forceEndBreak: function(component) {
    try {
        // Reset all break-related states
        const breakStates = {
            showBreakTimer: false,
            showMorningBreakTimer: false,
            showEveningBreakTimer: false,
            ShowBusy: false,
            showDialer: true,
            connectionStatus: "Connecting...",
            isUserAvailable: true,
            
            // Reset all break timers and elapsed times
            breakStartTime: null,
            morningBreakStartTime: null,
            eveningBreakStartTime: null,
            breakElapsedTime: 0,
            morningBreakElapsedTime: 0,
            eveningBreakElapsedTime: 0
        };

        // Update all states atomically
        Object.keys(breakStates).forEach(key => {
            component.set("v." + key, breakStates[key]);
        });

       

        // Clear any existing intervals
        let breakInterval = component.get("v.breakInterval");
        if (breakInterval) {
            clearInterval(breakInterval);
            component.set("v.breakInterval", null);
        }

        // Store updated state in session storage
        this.updateComponentState(component, breakStates);

    } catch (error) {
        console.error('Error in forceEndBreak:', error);
        this.showUserToast(
            "Error",
            "Failed to end break properly: " + error.message,
            "error"
        );
    }
},
               
         initializeBreakSync: function(component, helper) {
    try {
        const channel = new BroadcastChannel('softphoneBreakChannel');
        component.set('v.messageChannel', channel);
        
        channel.onmessage = function(event) {
            if (event.data.type === 'breakEnd') {
                console.log('Received break end message:', event.data);
                
                // Clear all break states and timers
                helper.clearAllBreakStates(component);
               
                // Update stored state
                const resetState = {
                    showDialer: true,
                    showBreakTimer: false,
                    showMorningBreakTimer: false,
                    showEveningBreakTimer: false,
                    ShowBusy: false,
                    breakType: null,
                    elapsedTime: 0,
                    startTime: null,
                    isBreakEnded: true,
                    timestamp: event.data.timestamp
                };
                
                sessionStorage.setItem('softphoneBreakState', JSON.stringify(resetState));
                localStorage.setItem('lastBreakEndTime', event.data.timestamp.toString());
            }
        };
    } catch (error) {
        console.error('Error initializing break sync:', error);
    }
},
            clearAllBreakStates: function(component) {
    // Clear all intervals
    const intervals = ['breakInterval', 'morningBreakInterval', 'eveningBreakInterval'];
    intervals.forEach(interval => {
        const timer = component.get(`v.${interval}`);
        if (timer) {
            clearInterval(timer);
            component.set(`v.${interval}`, null);
        }
    });

    // Reset all break-related attributes
    const breakAttributes = {
        breakElapsedTime: 0,
        morningBreakElapsedTime: 0,
        eveningBreakElapsedTime: 0,
        breakStartTime: null,
        morningBreakStartTime: null,
        eveningBreakStartTime: null,
        showBreakTimer: false,
        showMorningBreakTimer: false,
        showEveningBreakTimer: false,
        ShowBusy: false,
        showDialer: true
    };

    Object.entries(breakAttributes).forEach(([attr, value]) => {
        component.set(`v.${attr}`, value);
    });
},
            

            startBreakTimer: function(component, breakType) {
    const timerInterval = setInterval(() => {
        const breakState = JSON.parse(sessionStorage.getItem('softphoneBreakState') || '{}');
        
        // If break was ended, clear the timer
        if (breakState.isBreakEnded) {
            clearInterval(timerInterval);
            return;
        }
        
        const elapsedAttr = {
            'Break': 'breakElapsedTime',
            'MorningBreak': 'morningBreakElapsedTime',
            'EveningBreak': 'eveningBreakElapsedTime'
        }[breakType];
        
        const currentTime = new Date().getTime();
        const elapsedTime = Math.floor((currentTime - breakState.startTime) / 1000);
        
        component.set(`v.${elapsedAttr}`, elapsedTime);
    }, 1000);
    
    // Store the interval reference
    const intervalAttr = {
        'Break': 'breakInterval',
        'MorningBreak': 'morningBreakInterval',
        'EveningBreak': 'eveningBreakInterval'
    }[breakType];
    
    component.set(`v.${intervalAttr}`, timerInterval);
},
            
            checkBreakStateBeforeStart: function(component, breakType, callback) {
    try {
        const storedState = sessionStorage.getItem('softphoneState');
        if (storedState) {
            const state = JSON.parse(storedState);
            const currentTime = new Date().getTime();
            
            // If there's a stored break end time, clear all previous break data
            if (state.breakEndTime && state.breakEndTime > state.timestamp) {
                // Reset all timers and states
                this.resetAllTimers(component);
                
                // Clear stored state
                sessionStorage.removeItem('softphoneState');
                
                // Proceed with new break
                callback();
                return;
            }
            
            // If stored state is too old (more than 24 hours), clear it
            if (currentTime - state.timestamp > 24 * 60 * 60 * 1000) {
                sessionStorage.removeItem('softphoneState');
                callback();
                return;
            }
        }
        
        // If no stored state or checks pass, proceed with break
        callback();
        
    } catch (error) {
        console.error('Error checking break state before start:', error);
        // On error, proceed with break but log the error
        callback();
    }
},


resetAllTimers: function(component) {
    // Clear all intervals
    let intervals = [
        component.get("v.breakInterval"),
        component.get("v.morningBreakInterval"),
        component.get("v.eveningBreakInterval")
    ];
    
    intervals.forEach(interval => {
        if (interval) {
            clearInterval(interval);
        }
    });
    
    // Reset all timer-related attributes
    component.set("v.breakElapsedTime", 0);
    component.set("v.morningBreakElapsedTime", 0);
    component.set("v.eveningBreakElapsedTime", 0);
    
    // Reset all break start times
    component.set("v.breakStartTime", null);
    component.set("v.morningBreakStartTime", null);
    component.set("v.eveningBreakStartTime", null);
    
    // Clear interval references
    component.set("v.breakInterval", null);
    component.set("v.morningBreakInterval", null);
    component.set("v.eveningBreakInterval", null);
},

broadcastBreakEnd: function(component, breakType) {
    try {
        const channel = component.get('v.messageChannel');
        if (channel) {
            // Reset timers before broadcasting
            this.resetAllTimers(component);
            
            const message = {
                type: 'breakEnd',
                breakType: breakType,
                timestamp: new Date().getTime()
            };
            channel.postMessage(message);
            
            // Update local storage with reset timer values
            const currentState = {
                showDialer: true,
                showBreakTimer: false,
                showMorningBreakTimer: false,
                showEveningBreakTimer: false,
                ShowBusy: false,
                timestamp: message.timestamp,
                // Add reset timer values
                breakElapsedTime: 0,
                morningBreakElapsedTime: 0,
                eveningBreakElapsedTime: 0,
                breakStartTime: null,
                morningBreakStartTime: null,
                eveningBreakStartTime: null
            };
            sessionStorage.setItem('softphoneState', JSON.stringify(currentState));
        }
    } catch (error) {
        console.error('Error broadcasting break end:', error);
    }
},


checkBreakState: function(component, helper) {
    try {
        const storedState = sessionStorage.getItem('softphoneState');
        if (!storedState) return;
			
        const breakState = JSON.parse(storedState);
        const currentTime = new Date().getTime();
        
        // If break was ended in another tab, clear the state
        if (breakState.ended) {
            sessionStorage.removeItem('softphoneState');
            return;
        }
        
        // Restore break state
        switch(breakState.breakType) {
            case 'Break':
                component.set("v.showBreakTimer", true);
                component.set("v.breakStartTime", breakState.startTime);
                break;
            case 'MorningBreak':
                component.set("v.showMorningBreakTimer", true);
                component.set("v.morningBreakStartTime", breakState.startTime);
                break;
            case 'EveningBreak':
                component.set("v.showEveningBreakTimer", true);
                component.set("v.eveningBreakStartTime", breakState.startTime);
                break;
        }
        
        component.set("v.showDialer", false);
        
    } catch (error) {
        console.error('Error checking break state:', error);
    }
},

clearBreakState: function(component, breakType) {
    try {
        // Mark the break as ended in sessionStorage
        const storedState = sessionStorage.getItem('softphoneState');
        if (storedState) {
            const breakState = JSON.parse(storedState);
            breakState.ended = true;
            sessionStorage.setItem('softphoneState', JSON.stringify(breakState));
        }
        
        // Clear after a short delay to ensure other tabs receive the update
        setTimeout(() => {
            sessionStorage.removeItem('softphoneState');
        }, 1000);
        
    } catch (error) {
        console.error('Error clearing break state:', error);
    }
},
            fetchCallerTypeandLanguage : function (component,  callNumber) {
                console.log('fetchCallerTypeandLanguage:', callNumber);
                if (callNumber) {
                    setTimeout(() => {
                        const action = component.get("c.fetchCallerTypeandLanguage");
                        action.setParams({ callNumber: callNumber });
                    
                    action.setCallback(this, function (response) {
                        const state = response.getState();
                        if (state === "SUCCESS") {
                            console.log('CallerTypeandLanguage ---> ' + response.getReturnValue());
                            
                            component.set("v.callerTypeandLanguage", response.getReturnValue());
                            
                            // component.set("v.callerTypeandLanguage", response.getReturnValue());
                        } else {
                            console.error("Failed to fetch caller details: ", response.getError());
                        }
                    });
                    
                    $A.enqueueAction(action);
                }, 1000);
            }
        }      ,
     openInvestorSearchTab : function(component, session) {
            var workspaceAPI = component.find("workspace");
            let callerNumber = session.remote_identity._uri._user;
            console.log('openInvestorSearchTab:::callerNumber:::'+callerNumber);
            var url = '/lightning/n/Investor_Distributor_Search?callerNumber=' + encodeURIComponent(callerNumber);
            
            workspaceAPI.openTab({
                url: url,
                focus: true
            }).then(function(response) {
                console.log('New Investor Search tab opened: ' + response);
            }).catch(function(error) {
                console.error('Error opening Investor Search tab: ', error);
            });
        },
            openCallCenterCaseRecordTab : function(component, session) {
                let callerNumber = session.remote_identity._uri._user;
                const action = component.get("c.getExistingCase");
                action.setParams({
                    callNumber: callerNumber
               });
                action.setCallback(this, function(response) {
                    if (response.getState() === "SUCCESS") {
                        let result = response.getReturnValue();
                        console.log('getExistingCase:', result);
                        var workspaceAPI = component.find("workspace");
                        console.log('openCallCenterCaseRecordTab:::callerNumber:::'+callerNumber);
                        var url = '/lightning/n/Investor_Distributor_Search?callerNumber=' + encodeURIComponent(callerNumber);
                        if(result!= null && result !=''){
                            
                            workspaceAPI.openTab({
                                recordId : result,
                                focus: true
                            }).then(function(response) {
                                console.log('New Investor Search tab opened: ' + response);
                            }).catch(function(error) {
                                console.error('Error opening Investor Search tab: ', error);
                            });
                        }else{
                            workspaceAPI.openTab({
                                url: url,
                                focus: true
                            }).then(function(response) {
                                console.log('New Investor Search tab opened: ' + response);
                            }).catch(function(error) {
                                console.error('Error opening Investor Search tab: ', error);
                            });
                        }
                        
                        
                    } else {
                        console.error("Failed to fetch ExistingCase: ", response.getError());
                    }
                });
                $A.enqueueAction(action);
            },
            updateAgentExtensionStatus : function(component, statusCode) {
                let userDetails = component.get("v.userSettings");
                console.log("userDetails: ",userDetails);
                let currentAgent = component.get("v.userAgent");
                const action = component.get("c.updateAgentExtensionStatus");
                action.setParams({
                    statusCode: statusCode, 
                    agentId:userDetails.ctiPort, 
                    serviceId: "26" 
                });;
                action.setCallback(this, function(response) {
                    if (response.getState() === "SUCCESS") {
                        let result = response.getReturnValue();
                        console.log('Extension status updated:', result);
                        component.set("v.userSettings", userSetting);
                        helper.initializeSIP(component, helper);
                        if(statusCode == "1"){
                            //component.set("v.userSettings", userSetting);
                            //helper.initializeSIP(component, helper); 
                        }else if(statusCode == "2"){
                            component.set("v.connectionStatus", "Connected");
                            component.set("v.isConnected", true);
                            component.set("v.isUserAvailable", true);//added for agent 
                            userSetting.ctiUserPreference = 'Available';
                            helper.showUserToast(
                                "Break Started",
                                `You are now on ${status}`,
                                "info"
                            );
                        }else if(statusCode == "0"){
                            if (userAgent) {
                                userAgent.unregister();
                                userAgent.stop();
                            }
                            
                            component.set("v.userAgent", null);
                            component.set("v.userSettings", userSetting);
                            component.set("v.isUserAvailable", false);
                            component.set("v.connectionStatus", "Not Connected");
                            component.set("v.isConnected", false);
                            helper.showUserToast(
                                "Status Changed",
                                "User status changed to Unavailable",
                                "info"
                            );
                        }
                        
                    }else{
                        
                        if(statusCode == "1"){
                            component.set("v.connectionStatus", "Not Connected");
                            component.set("v.isUserAvailable", false);
                        }
                        console.error("Failed to update user settings: ", response.getError());
                        helper.showUserToast(
                            "Error",
                            "Failed to update user settings",
                            "error"
                        );
                    }
                });
                $A.enqueueAction(action);
            },
                
               startSipRefreshTimer: function(component, helper) {
    console.log('[SIP REFRESH] Starting SIP refresh timer');
    helper.clearSipRefreshTimer(component); // Avoid multiple intervals

    let interval = setInterval($A.getCallback(function() {
        let connectedSince = component.get("v.sipConnectedSince");
        let now = Date.now();
        let fiveMinutes = 10 * 60 * 1000; // Use 1 * 60 * 1000 for 1 min testing
        let isAvailable = component.get("v.isUserAvailable");
        let isConnected = component.get("v.isConnected");
        let isIncomingCall = component.get("v.isIncomingCall");
        let isOutgoingCall = component.get("v.isOutgoingCall");
        let isRinging = component.get("v.startRing");
        let inCall = isIncomingCall || isOutgoingCall || isRinging;

        // Debug log
        console.log('[SIP REFRESH] Timer check:', {
            isAvailable, isConnected, isIncomingCall, isOutgoingCall, isRinging, inCall, connectedSince, elapsed: connectedSince ? (now - connectedSince) / 1000 : 0
        });

        // If agent is available, connected, not in a call, and 5 min elapsed, show popup
        if (isAvailable && isConnected && !inCall && connectedSince && (now - connectedSince > fiveMinutes)) {
            console.log('[SIP REFRESH] 5 minutes elapsed, showing refresh popup');
            component.set("v.showSipRefresh", true);
            component.set("v.showDialer", false);

            // Open the utility bar
            let utilityAPI = component.find("utilitybar");
            if (utilityAPI) {
                utilityAPI.openUtility();
            }
            helper.clearSipRefreshTimer(component); // Only show once per session
            return; // No need to check further
        }

        // If a call starts (incoming, outgoing, or ringing), hide popup and clear timer
       /* if (inCall) {
            if (component.get("v.showSipRefresh")) {
                console.log('[SIP REFRESH] Hiding popup due to call start');
            }
            component.set("v.showSipRefresh", false);
            helper.clearSipRefreshTimer(component);
        }*/

        // If agent goes unavailable, also hide popup and clear timer
        /*if (!isAvailable) {
            component.set("v.showSipRefresh", false);
            helper.clearSipRefreshTimer(component);
        }*/
    }), 60000); // every 1 minute

    component.set("v.sipRefreshInterval", interval);
},
     
    /*startSipRefreshTimer: function(component, helper) {
        console.log('Timer started');
        helper.clearSipRefreshTimer(component); // Avoid multiple intervals
        let interval = setInterval($A.getCallback(function() {
            let connectedSince = component.get("v.sipConnectedSince");
            let now = Date.now();
            let fiveMinutes = 1 * 60 * 1000;
            let isAvailable = component.get("v.isUserAvailable");
            let isConnected = component.get("v.isConnected");
            let inCall = component.get("v.isOutgoingCall") || component.get("v.isIncomingCall") || component.get("v.startRing");
            if (isAvailable && isConnected && !inCall && connectedSince && (now - connectedSince > fiveMinutes)) {
                console.log('utility open started');
                component.set("v.showSipRefresh", true);
                component.set("v.showDialer", false);
                // Open the utility bar
                let utilityAPI = component.find("utilitybar");
                if (utilityAPI) {
                    utilityAPI.openUtility();
                }
                helper.clearSipRefreshTimer(component); // Only show once per session
            }
            // If agent goes unavailable or in call, hide the LWC and clear timer
            if (inCall) {
                component.set("v.showSipRefresh", false);
                component.set("v.isIncomingCall", true);
                helper.clearSipRefreshTimer(component);
                console.log('Ring Started');
            }
        }), 60000); // every 1 minute
        component.set("v.sipRefreshInterval", interval);
    },*/

    clearSipRefreshTimer: function(component) {
        let interval = component.get("v.sipRefreshInterval");
        if (interval) {
            clearInterval(interval);
            component.set("v.sipRefreshInterval", null);
        }
    },

                
        openCallLogPage: function(component, session) {
            console.log('open the call log record');
            
            // Get the callLogId that was already created in makeCall method
            let callLogId = component.get("v.callLogId");
            
            if (callLogId) {
                console.log('Navigating to CallLog record:', callLogId);
                
                // Navigate to the CallLog record
                var navEvt = $A.get("e.force:navigateToSObject");
                navEvt.setParams({
                    "recordId": callLogId,
                    "slideDevName": "detail"
                });
                navEvt.fire();
                
                console.log('Navigation event fired for CallLog record');
            } else {
                console.error('No callLogId found for navigation');
                helper.showUserToast(
                    "Navigation Error", 
                    "Could not navigate to Call Log record", 
                    "error"
                );
            }
        },
   

  
})